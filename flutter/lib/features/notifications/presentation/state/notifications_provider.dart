import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/providers/app_settings_providers.dart';
import '../../../reader/presentation/state/reader_state_notifier.dart';
import '../../data/notifications_repository.dart';
import '../../domain/church_notification.dart';

enum NotificationFilterTab {
  all,
  unread,
  general,
  localScope,
  devotional,
}

class NotificationsState {
  final List<TenantChurchContext> tenants;
  final String? selectedTenantId; // null => Vista unificada multi-iglesia
  final NotificationFilterTab selectedFilter;
  final List<ChurchNotification> items;
  final List<NotificationTopicPreference> topicPreferences;
  final Set<String> subscribedTopics;
  final bool isLoaded;
  final bool isSyncing;
  final bool isApiConfigured;
  final String? nextCursor;
  final String? errorMessage;
  final DateTime? lastSyncedAt;

  const NotificationsState({
    this.tenants = const [],
    this.selectedTenantId,
    this.selectedFilter = NotificationFilterTab.all,
    this.items = const [],
    this.topicPreferences = const [],
    this.subscribedTopics = const {},
    this.isLoaded = false,
    this.isSyncing = false,
    this.isApiConfigured = false,
    this.nextCursor,
    this.errorMessage,
    this.lastSyncedAt,
  });

  int get totalUnreadCount => items.where((n) => !n.isRead).length;

  int unreadCountForTenant(String? tenantId) {
    if (tenantId == null) return totalUnreadCount;
    return items.where((n) => n.churchId == tenantId && !n.isRead).length;
  }

  List<ChurchNotification> get filteredItems {
    return items.where((item) {
      if (selectedTenantId != null && item.churchId != selectedTenantId) {
        return false;
      }
      switch (selectedFilter) {
        case NotificationFilterTab.all:
          return true;
        case NotificationFilterTab.unread:
          return !item.isRead;
        case NotificationFilterTab.general:
          return item.scope == NotificationScope.general;
        case NotificationFilterTab.localScope:
          return item.scope == NotificationScope.sede ||
              item.scope == NotificationScope.anexo ||
              item.scope == NotificationScope.celula ||
              item.scope == NotificationScope.ministry;
        case NotificationFilterTab.devotional:
          return item.category == NotificationCategory.devotional ||
              item.scope == NotificationScope.personal;
      }
    }).toList()
      ..sort((a, b) {
        if (a.isPinned != b.isPinned) return a.isPinned ? -1 : 1;
        if (a.isRead != b.isRead) return a.isRead ? 1 : -1;
        return b.createdAt.compareTo(a.createdAt);
      });
  }

  NotificationsState copyWith({
    List<TenantChurchContext>? tenants,
    String? selectedTenantId,
    bool clearSelectedTenant = false,
    NotificationFilterTab? selectedFilter,
    List<ChurchNotification>? items,
    List<NotificationTopicPreference>? topicPreferences,
    Set<String>? subscribedTopics,
    bool? isLoaded,
    bool? isSyncing,
    bool? isApiConfigured,
    String? nextCursor,
    bool clearNextCursor = false,
    String? errorMessage,
    bool clearError = false,
    DateTime? lastSyncedAt,
  }) {
    return NotificationsState(
      tenants: tenants ?? this.tenants,
      selectedTenantId: clearSelectedTenant
          ? null
          : (selectedTenantId ?? this.selectedTenantId),
      selectedFilter: selectedFilter ?? this.selectedFilter,
      items: items ?? this.items,
      topicPreferences: topicPreferences ?? this.topicPreferences,
      subscribedTopics: subscribedTopics ?? this.subscribedTopics,
      isLoaded: isLoaded ?? this.isLoaded,
      isSyncing: isSyncing ?? this.isSyncing,
      isApiConfigured: isApiConfigured ?? this.isApiConfigured,
      nextCursor:
          clearNextCursor ? null : (nextCursor ?? this.nextCursor),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
    );
  }
}

class NotificationsNotifier extends StateNotifier<NotificationsState> {
  final NotificationsDataSource _repository;

  NotificationsNotifier(this._repository)
      : super(
          NotificationsState(
            isApiConfigured: _repository.isApiConfigured,
          ),
        ) {
    _initialize();
  }

  Future<void> _initialize() async {
    await _hydrateFromLocalCache();
    if (_repository.isApiConfigured) {
      await refresh();
    }
  }

  Future<void> _hydrateFromLocalCache() async {
    try {
      final cachedFeed = await _repository.loadCachedFeed();
      final readIds = await _repository.loadReadIds();
      final dismissedIds = await _repository.loadDismissedIds();
      final savedTopics = await _repository.loadSubscribedTopics();
      final savedTenant = await _repository.loadSelectedTenantId();

      final hydratedItems = _applyLocalFlags(
        cachedFeed.notifications,
        readIds: readIds,
        dismissedIds: dismissedIds,
      );

      final effectiveTopics = savedTopics.isNotEmpty
          ? savedTopics
          : cachedFeed.topicPreferences
              .where((t) => t.isEnabled)
              .map((t) => t.id)
              .toSet();

      state = state.copyWith(
        tenants: cachedFeed.tenants,
        items: hydratedItems,
        topicPreferences: cachedFeed.topicPreferences,
        subscribedTopics: effectiveTopics,
        selectedTenantId: savedTenant,
        clearSelectedTenant: savedTenant == null || savedTenant.isEmpty,
        nextCursor: cachedFeed.nextCursor,
        isApiConfigured: _repository.isApiConfigured,
        isLoaded: true,
      );
    } catch (_) {
      state = state.copyWith(
        isApiConfigured: _repository.isApiConfigured,
        isLoaded: true,
      );
    }
  }

  List<ChurchNotification> _applyLocalFlags(
    List<ChurchNotification> rawItems, {
    required Set<String> readIds,
    required Set<String> dismissedIds,
  }) {
    return rawItems
        .where((item) => !dismissedIds.contains(item.id))
        .map(
          (item) => (item.isRead || readIds.contains(item.id))
              ? item.copyWith(isRead: true)
              : item,
        )
        .toList();
  }

  /// Fetches the latest multi-tenant notifications, church contexts, and
  /// topic preferences from the backend API and caches them locally.
  Future<void> refresh() async {
    if (!_repository.isApiConfigured) {
      state = state.copyWith(
        isApiConfigured: false,
        isSyncing: false,
        clearError: true,
      );
      return;
    }

    state = state.copyWith(
      isSyncing: true,
      isApiConfigured: true,
      clearError: true,
    );

    try {
      final response = await _repository.fetchFeed(
        tenantId: state.selectedTenantId,
      );
      final readIds = await _repository.loadReadIds();
      final dismissedIds = await _repository.loadDismissedIds();

      final mergedItems = _applyLocalFlags(
        response.notifications,
        readIds: readIds,
        dismissedIds: dismissedIds,
      );

      final updatedTopics = response.topicPreferences.isNotEmpty
          ? response.topicPreferences
              .where((t) => t.isEnabled)
              .map((t) => t.id)
              .toSet()
          : state.subscribedTopics;

      await _repository.saveCachedFeed(
        NotificationsFeedResponse(
          tenants: response.tenants,
          notifications: mergedItems,
          topicPreferences: response.topicPreferences,
          nextCursor: response.nextCursor,
        ),
      );
      if (response.topicPreferences.isNotEmpty) {
        await _repository.saveSubscribedTopics(updatedTopics);
      }

      state = state.copyWith(
        tenants: response.tenants,
        items: mergedItems,
        topicPreferences: response.topicPreferences,
        subscribedTopics: updatedTopics,
        nextCursor: response.nextCursor,
        clearNextCursor: response.nextCursor == null,
        isLoaded: true,
        isSyncing: false,
        lastSyncedAt: DateTime.now(),
        clearError: true,
      );
    } catch (e) {
      state = state.copyWith(
        isSyncing: false,
        errorMessage: 'No se pudieron sincronizar las notificaciones.',
      );
    }
  }

  /// Loads the next page when cursor-based pagination is provided by the API.
  Future<void> loadMore() async {
    final cursor = state.nextCursor;
    if (!_repository.isApiConfigured ||
        state.isSyncing ||
        cursor == null ||
        cursor.isEmpty) {
      return;
    }

    state = state.copyWith(isSyncing: true, clearError: true);
    try {
      final response = await _repository.fetchFeed(
        tenantId: state.selectedTenantId,
        cursor: cursor,
      );
      final readIds = await _repository.loadReadIds();
      final dismissedIds = await _repository.loadDismissedIds();

      final incoming = _applyLocalFlags(
        response.notifications,
        readIds: readIds,
        dismissedIds: dismissedIds,
      );

      final existingIds = state.items.map((e) => e.id).toSet();
      final merged = [
        ...state.items,
        ...incoming.where((e) => !existingIds.contains(e.id)),
      ];

      await _repository.saveCachedFeed(
        NotificationsFeedResponse(
          tenants: response.tenants.isNotEmpty
              ? response.tenants
              : state.tenants,
          notifications: merged,
          topicPreferences: state.topicPreferences,
          nextCursor: response.nextCursor,
        ),
      );

      state = state.copyWith(
        items: merged,
        nextCursor: response.nextCursor,
        clearNextCursor: response.nextCursor == null,
        isSyncing: false,
      );
    } catch (_) {
      state = state.copyWith(isSyncing: false);
    }
  }

  /// Inserts or updates a notification received from FCM push or deep link.
  Future<void> ingestNotification(ChurchNotification notification) async {
    final exists = state.items.any((item) => item.id == notification.id);
    final updatedItems = exists
        ? state.items
            .map((item) => item.id == notification.id ? notification : item)
            .toList()
        : [notification, ...state.items];

    state = state.copyWith(items: updatedItems);
    await _persistFeedCache();
  }

  Future<void> ingestFromRemotePayload(Map<String, dynamic> payload) async {
    final notification = ChurchNotification.fromJson(payload);
    if (notification.id.isEmpty) return;
    await ingestNotification(notification);
  }

  Future<void> registerDeviceToken(String token, {String? platform}) async {
    await _repository.registerDeviceToken(token: token, platform: platform);
  }

  void selectFilter(NotificationFilterTab filter) {
    state = state.copyWith(selectedFilter: filter);
  }

  Future<void> selectTenant(String? churchId) async {
    if (churchId == null || churchId.isEmpty) {
      state = state.copyWith(clearSelectedTenant: true);
      await _repository.saveSelectedTenantId(null);
    } else {
      state = state.copyWith(selectedTenantId: churchId);
      await _repository.saveSelectedTenantId(churchId);
    }
  }

  Future<void> markAsRead(String id) async {
    final updatedItems = state.items
        .map((item) => item.id == id ? item.copyWith(isRead: true) : item)
        .toList();
    state = state.copyWith(items: updatedItems);

    final readIds =
        updatedItems.where((item) => item.isRead).map((item) => item.id).toSet();
    await _repository.saveReadIds(readIds);
    await _persistFeedCache();
    await _repository.markAsRead(id);
  }

  Future<void> markAllAsRead() async {
    final targetTenant = state.selectedTenantId;
    final updatedItems = state.items.map((item) {
      if (targetTenant == null || item.churchId == targetTenant) {
        return item.copyWith(isRead: true);
      }
      return item;
    }).toList();

    state = state.copyWith(items: updatedItems);

    final readIds =
        updatedItems.where((item) => item.isRead).map((item) => item.id).toSet();
    await _repository.saveReadIds(readIds);
    await _persistFeedCache();
    await _repository.markAllAsRead(tenantId: targetTenant);
  }

  Future<void> dismissNotification(String id) async {
    final updatedItems = state.items.where((item) => item.id != id).toList();
    state = state.copyWith(items: updatedItems);

    final dismissedIds = await _repository.loadDismissedIds();
    dismissedIds.add(id);
    await _repository.saveDismissedIds(dismissedIds);
    await _persistFeedCache();
    await _repository.dismissNotification(id);
  }

  Future<void> toggleTopicSubscription(String topicId) async {
    final updated = Set<String>.from(state.subscribedTopics);
    final bool isNowEnabled;
    if (updated.contains(topicId)) {
      updated.remove(topicId);
      isNowEnabled = false;
    } else {
      updated.add(topicId);
      isNowEnabled = true;
    }

    final updatedPrefs = state.topicPreferences
        .map((p) => p.id == topicId ? p.copyWith(isEnabled: isNowEnabled) : p)
        .toList();

    state = state.copyWith(
      subscribedTopics: updated,
      topicPreferences: updatedPrefs,
    );
    await _repository.saveSubscribedTopics(updated);
    await _persistFeedCache();
    await _repository.updateTopicPreferences(updated);
  }

  Future<void> _persistFeedCache() async {
    await _repository.saveCachedFeed(
      NotificationsFeedResponse(
        tenants: state.tenants,
        notifications: state.items,
        topicPreferences: state.topicPreferences,
        nextCursor: state.nextCursor,
      ),
    );
  }
}

final notificationsRepositoryProvider =
    Provider<NotificationsDataSource>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  final db = ref.watch(appDatabaseProvider);
  return NotificationsApiRepository(
    apiClient: apiClient,
    database: db,
  );
});

final notificationsProvider =
    StateNotifierProvider<NotificationsNotifier, NotificationsState>((ref) {
  final repository = ref.watch(notificationsRepositoryProvider);
  return NotificationsNotifier(repository);
});

final unreadNotificationsCountProvider = Provider<int>((ref) {
  final notifState = ref.watch(notificationsProvider);
  return notifState.unreadCountForTenant(notifState.selectedTenantId);
});
