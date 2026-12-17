import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../../../core/network/api_client.dart';
import '../../../core/storage/app_database.dart';
import '../domain/church_notification.dart';

/// Contract for multi-tenant church notifications data access
/// (REST API + local SQLite offline cache).
abstract class NotificationsDataSource {
  bool get isApiConfigured;

  Future<NotificationsFeedResponse> fetchFeed({
    String? tenantId,
    String? cursor,
    int limit = 50,
  });

  Future<void> markAsRead(String notificationId);
  Future<void> markAllAsRead({String? tenantId});
  Future<void> dismissNotification(String notificationId);
  Future<void> updateTopicPreferences(Set<String> subscribedTopics);
  Future<void> registerDeviceToken({
    required String token,
    String? platform,
  });

  Future<NotificationsFeedResponse> loadCachedFeed();
  Future<void> saveCachedFeed(NotificationsFeedResponse feed);
  Future<Set<String>> loadReadIds();
  Future<void> saveReadIds(Set<String> ids);
  Future<Set<String>> loadDismissedIds();
  Future<void> saveDismissedIds(Set<String> ids);
  Future<Set<String>> loadSubscribedTopics();
  Future<void> saveSubscribedTopics(Set<String> topics);
  Future<String?> loadSelectedTenantId();
  Future<void> saveSelectedTenantId(String? tenantId);
}

/// API-ready repository backed by [ApiClient] and offline-cached in [AppDatabase].
///
/// Expected backend REST endpoints (relative to `ApiClient.baseUrl`):
/// - `GET    /api/v1/notifications?tenant_id=&cursor=&limit=`
/// - `POST   /api/v1/notifications/{id}/read`
/// - `POST   /api/v1/notifications/read-all`
/// - `DELETE /api/v1/notifications/{id}`
/// - `PUT    /api/v1/notifications/preferences`
/// - `POST   /api/v1/notifications/devices`
class NotificationsApiRepository implements NotificationsDataSource {
  final ApiClient _apiClient;
  final AppDatabase _database;

  static const String _feedCacheKey = 'notifications_feed_cache_v1';
  static const String _readIdsSettingKey = 'notifications_read_ids_v1';
  static const String _dismissedIdsSettingKey = 'notifications_dismissed_ids_v1';
  static const String _topicsSettingKey = 'notifications_subscribed_topics_v1';
  static const String _tenantSettingKey = 'notifications_selected_tenant_v1';

  NotificationsApiRepository({
    required ApiClient apiClient,
    required AppDatabase database,
  })  : _apiClient = apiClient,
        _database = database;

  @override
  bool get isApiConfigured => _apiClient.baseUrl.trim().isNotEmpty;

  @override
  Future<NotificationsFeedResponse> fetchFeed({
    String? tenantId,
    String? cursor,
    int limit = 50,
  }) async {
    if (!isApiConfigured) {
      return loadCachedFeed();
    }

    final queryParams = <String, String>{
      'limit': '$limit',
      if (tenantId != null && tenantId.isNotEmpty) 'tenant_id': tenantId,
      if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
    };
    final queryString = Uri(queryParameters: queryParams).query;
    final endpoint = '/api/v1/notifications?$queryString';

    final response = await _apiClient.get(endpoint, requiresAuth: true);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        'Error al sincronizar notificaciones (${response.statusCode}).',
      );
    }

    final decoded = jsonDecode(response.body);
    if (decoded is List) {
      final items = decoded
          .whereType<Map<String, dynamic>>()
          .map(ChurchNotification.fromJson)
          .toList();
      return NotificationsFeedResponse(notifications: items);
    }
    if (decoded is Map<String, dynamic>) {
      return NotificationsFeedResponse.fromJson(decoded);
    }
    return const NotificationsFeedResponse();
  }

  @override
  Future<void> markAsRead(String notificationId) async {
    if (!isApiConfigured) return;
    try {
      await _apiClient.post(
        '/api/v1/notifications/$notificationId/read',
        requiresAuth: true,
      );
    } catch (e) {
      debugPrint('[NotificationsApiRepository] markAsRead sync deferred: $e');
    }
  }

  @override
  Future<void> markAllAsRead({String? tenantId}) async {
    if (!isApiConfigured) return;
    try {
      await _apiClient.post(
        '/api/v1/notifications/read-all',
        body: {
          if (tenantId != null && tenantId.isNotEmpty) 'tenant_id': tenantId,
        },
        requiresAuth: true,
      );
    } catch (e) {
      debugPrint(
          '[NotificationsApiRepository] markAllAsRead sync deferred: $e');
    }
  }

  @override
  Future<void> dismissNotification(String notificationId) async {
    if (!isApiConfigured) return;
    try {
      await _apiClient.delete(
        '/api/v1/notifications/$notificationId',
        requiresAuth: true,
      );
    } catch (e) {
      debugPrint(
          '[NotificationsApiRepository] dismissNotification sync deferred: $e');
    }
  }

  @override
  Future<void> updateTopicPreferences(Set<String> subscribedTopics) async {
    if (!isApiConfigured) return;
    try {
      await _apiClient.put(
        '/api/v1/notifications/preferences',
        body: {'subscribed_topics': subscribedTopics.toList()},
        requiresAuth: true,
      );
    } catch (e) {
      debugPrint(
          '[NotificationsApiRepository] updateTopicPreferences sync deferred: $e');
    }
  }

  @override
  Future<void> registerDeviceToken({
    required String token,
    String? platform,
  }) async {
    if (!isApiConfigured || token.trim().isEmpty) return;
    await _apiClient.post(
      '/api/v1/notifications/devices',
      body: {
        'token': token.trim(),
        if (platform != null && platform.isNotEmpty) 'platform': platform,
      },
      requiresAuth: true,
    );
  }

  @override
  Future<NotificationsFeedResponse> loadCachedFeed() async {
    try {
      final raw = await _database.getSetting(_feedCacheKey);
      if (raw == null || raw.isEmpty) {
        return const NotificationsFeedResponse();
      }
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return NotificationsFeedResponse.fromJson(decoded);
      }
    } catch (e) {
      debugPrint('[NotificationsApiRepository] loadCachedFeed error: $e');
    }
    return const NotificationsFeedResponse();
  }

  @override
  Future<void> saveCachedFeed(NotificationsFeedResponse feed) async {
    try {
      await _database.saveSetting(_feedCacheKey, jsonEncode(feed.toJson()));
    } catch (e) {
      debugPrint('[NotificationsApiRepository] saveCachedFeed error: $e');
    }
  }

  @override
  Future<Set<String>> loadReadIds() => _loadIdSet(_readIdsSettingKey);

  @override
  Future<void> saveReadIds(Set<String> ids) =>
      _saveIdSet(_readIdsSettingKey, ids);

  @override
  Future<Set<String>> loadDismissedIds() => _loadIdSet(_dismissedIdsSettingKey);

  @override
  Future<void> saveDismissedIds(Set<String> ids) =>
      _saveIdSet(_dismissedIdsSettingKey, ids);

  @override
  Future<Set<String>> loadSubscribedTopics() => _loadIdSet(_topicsSettingKey);

  @override
  Future<void> saveSubscribedTopics(Set<String> topics) =>
      _saveIdSet(_topicsSettingKey, topics);

  @override
  Future<String?> loadSelectedTenantId() async {
    try {
      final raw = await _database.getSetting(_tenantSettingKey);
      if (raw == null || raw.isEmpty) return null;
      return raw;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> saveSelectedTenantId(String? tenantId) async {
    await _database.saveSetting(_tenantSettingKey, tenantId ?? '');
  }

  Future<Set<String>> _loadIdSet(String key) async {
    try {
      final raw = await _database.getSetting(key);
      if (raw == null || raw.isEmpty) return <String>{};
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded.map((e) => e.toString()).toSet();
      }
    } catch (_) {}
    return <String>{};
  }

  Future<void> _saveIdSet(String key, Set<String> values) async {
    await _database.saveSetting(key, jsonEncode(values.toList()));
  }
}
