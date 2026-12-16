import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/storage/app_database.dart';
import '../../../reader/presentation/state/reader_state_notifier.dart';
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
  final Set<String> subscribedTopics;
  final bool isLoaded;

  const NotificationsState({
    required this.tenants,
    this.selectedTenantId,
    this.selectedFilter = NotificationFilterTab.all,
    required this.items,
    required this.subscribedTopics,
    this.isLoaded = false,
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
    Set<String>? subscribedTopics,
    bool? isLoaded,
  }) {
    return NotificationsState(
      tenants: tenants ?? this.tenants,
      selectedTenantId: clearSelectedTenant
          ? null
          : (selectedTenantId ?? this.selectedTenantId),
      selectedFilter: selectedFilter ?? this.selectedFilter,
      items: items ?? this.items,
      subscribedTopics: subscribedTopics ?? this.subscribedTopics,
      isLoaded: isLoaded ?? this.isLoaded,
    );
  }
}

class NotificationsNotifier extends StateNotifier<NotificationsState> {
  final AppDatabase _database;

  static const String _readIdsSettingKey = 'notifications_read_ids_v1';
  static const String _dismissedIdsSettingKey = 'notifications_dismissed_ids_v1';
  static const String _topicsSettingKey = 'notifications_subscribed_topics_v1';
  static const String _tenantSettingKey = 'notifications_selected_tenant_v1';

  NotificationsNotifier(this._database)
      : super(
          NotificationsState(
            tenants: _defaultTenants(),
            items: _seedNotifications(),
            subscribedTopics: const {
              'church_all',
              'sede_central',
              'celula_betel',
              'daily_devotional',
            },
          ),
        ) {
    _hydrateFromLocalDb();
  }

  static List<TenantChurchContext> _defaultTenants() {
    return const [
      TenantChurchContext(
        churchId: 'church_elshaddai_central',
        churchName: 'Iglesia El-Shaddai',
        sedeId: 'sede_central',
        sedeName: 'Sede Central',
        celulaName: 'Célula Betel',
        roleBadge: 'Miembro Activo',
        accentColorValue: 0xFF0B2B68,
      ),
      TenantChurchContext(
        churchId: 'church_monte_sion',
        churchName: 'Red Bíblica Monte Sion',
        sedeId: 'sede_norte',
        sedeName: 'Anexo Norte',
        roleBadge: 'Invitado',
        accentColorValue: 0xFF4E53A4,
      ),
    ];
  }

  static List<ChurchNotification> _seedNotifications() {
    final now = DateTime.now();
    return [
      ChurchNotification(
        id: 'notif_001',
        churchId: 'church_elshaddai_central',
        churchName: 'Iglesia El-Shaddai',
        sedeId: 'sede_central',
        sedeName: 'Toda la Iglesia',
        scope: NotificationScope.general,
        category: NotificationCategory.event,
        priority: NotificationPriority.high,
        targetTopic: 'church_all',
        title: 'Vigilia Unida de Oración: "El-Shaddai es Fiel"',
        body:
            'Este viernes a las 20:00 hrs nos reuniremos en el Templo Central (Av. La Paz 1420) para nuestra Vigilia Unida de Oración y Adoración.\n\n'
            '• 20:00 hrs: Tiempo de alabanza y lectura congregacional de Salmos 91.\n'
            '• 21:15 hrs: Palabra pastoral y oración por las familias, sedes y células.\n'
            '• Servicios habilitados: Cafetería abierta desde las 19:30 hrs y cuidado infantil hasta las 22:30 hrs.\n\n'
            'Si no puedes asistir presencialmente, conéctate con toda tu familia y acompáñanos en oración desde casa.',
        senderName: 'Pastor David Ben-David',
        senderRole: 'Pastor General',
        scriptureRef: 'Salmos 91:1-2',
        bookId: 'PSA',
        chapter: 91,
        verse: 1,
        deepLink: 'sanctuary://read?book=PSA&chapter=91&verse=1',
        createdAt: now.subtract(const Duration(minutes: 35)),
        isPinned: true,
      ),
      ChurchNotification(
        id: 'notif_002',
        churchId: 'church_elshaddai_central',
        churchName: 'Iglesia El-Shaddai',
        sedeId: 'sede_central',
        sedeName: 'Célula Betel · Familias',
        celulaId: 'cel_c01',
        scope: NotificationScope.celula,
        category: NotificationCategory.cellGroup,
        priority: NotificationPriority.normal,
        targetTopic: 'celula_betel',
        title: 'Lectura guía para la reunión de esta semana',
        body:
            '¡Hola familia de la Célula Betel! Esta semana estaremos estudiando Mateo 5:1-12 (Las Bienaventuranzas).\n\n'
            'Te animamos a leer el pasaje con calma antes del jueves, subrayar el versículo que más hable a tu corazón y traer tus notas guardadas desde la app para compartir en grupo.\n\n'
            'Nos vemos a las 19:30 hrs en casa de los anfitriones.',
        senderName: 'Líder Marcos Morales',
        senderRole: 'Líder de Célula',
        scriptureRef: 'Mateo 5:1-12',
        bookId: 'MAT',
        chapter: 5,
        verse: 3,
        deepLink: 'sanctuary://read?book=MAT&chapter=5&verse=3',
        createdAt: now.subtract(const Duration(hours: 3)),
      ),
      ChurchNotification(
        id: 'notif_003',
        churchId: 'church_elshaddai_central',
        churchName: 'Iglesia El-Shaddai',
        sedeId: 'sede_central',
        sedeName: 'Sede Central',
        scope: NotificationScope.personal,
        category: NotificationCategory.devotional,
        priority: NotificationPriority.normal,
        targetTopic: 'daily_devotional',
        title: 'Versículo y Devocional del Día disponible',
        body:
            '«Lámpara es a mis pies tu palabra, y lumbrera a mi camino.» (Salmos 119:105)\n\n'
            'Reflexión de hoy: En medio de decisiones importantes, la Palabra de Dios no solo ilumina el destino lejano, sino también el próximo paso concreto que debes dar hoy con fe y obediencia.\n\n'
            'Toca el botón inferior para abrir el capítulo completo en tu Lector Bíblico.',
        senderName: 'Santuario Digital',
        senderRole: 'Devocional Diario',
        scriptureRef: 'Salmos 119:105',
        bookId: 'PSA',
        chapter: 119,
        verse: 105,
        deepLink: 'sanctuary://read?book=PSA&chapter=119&verse=105',
        createdAt: now.subtract(const Duration(hours: 8)),
      ),
      ChurchNotification(
        id: 'notif_004',
        churchId: 'church_monte_sion',
        churchName: 'Red Bíblica Monte Sion',
        sedeId: 'sede_norte',
        sedeName: 'Anexo Norte',
        annexId: 'annex_norte',
        scope: NotificationScope.anexo,
        category: NotificationCategory.announcement,
        priority: NotificationPriority.normal,
        targetTopic: 'annex_norte',
        title: 'Escuela Bíblica de Hermenéutica este sábado',
        body:
            'Ejemplo de aislamiento Multi-Tenant: este comunicado está dirigido únicamente a los miembros suscritos al Anexo Norte de la congregación Red Bíblica Monte Sion.\n\n'
            'Este sábado de 09:30 a 12:00 hrs continuaremos con el Módulo II de Exégesis y Hermenéutica Bíblica basado en 2 Timoteo 2:15. No olvides traer tu Biblia de estudio y cuaderno de apuntes.',
        senderName: 'Hno. Gabriel Cruz',
        senderRole: 'Coordinador Académico',
        scriptureRef: '2 Timoteo 2:15',
        bookId: '2TI',
        chapter: 2,
        verse: 15,
        createdAt: now.subtract(const Duration(days: 1)),
        isRead: true,
      ),
      ChurchNotification(
        id: 'notif_005',
        churchId: 'church_elshaddai_central',
        churchName: 'Iglesia El-Shaddai',
        sedeId: 'sede_central',
        sedeName: 'Sede Central',
        scope: NotificationScope.sede,
        category: NotificationCategory.membership,
        priority: NotificationPriority.normal,
        targetTopic: 'sede_central',
        title: 'Perfil de congregación sincronizado',
        body:
            'Tu membresía vinculada a Iglesia El-Shaddai (Sede Central) ha quedado configurada correctamente.\n\n'
            'Desde aquí recibirás avisos de tu sede, calendarios de eventos, apuntes de púlpito y actualizaciones pastorales incluso cuando consultes tus mensajes en modo offline.',
        senderName: 'Secretaría Eclesial',
        senderRole: 'Administración',
        targetTabIndex: 5,
        createdAt: now.subtract(const Duration(days: 2)),
        isRead: true,
      ),
    ];
  }

  Future<void> _hydrateFromLocalDb() async {
    try {
      final readRaw = await _database.getSetting(_readIdsSettingKey);
      final dismissedRaw = await _database.getSetting(_dismissedIdsSettingKey);
      final topicsRaw = await _database.getSetting(_topicsSettingKey);
      final tenantRaw = await _database.getSetting(_tenantSettingKey);

      final Set<String> readIds = readRaw != null && readRaw.isNotEmpty
          ? (jsonDecode(readRaw) as List).map((e) => e.toString()).toSet()
          : <String>{};

      final Set<String> dismissedIds =
          dismissedRaw != null && dismissedRaw.isNotEmpty
              ? (jsonDecode(dismissedRaw) as List)
                  .map((e) => e.toString())
                  .toSet()
              : <String>{};

      final Set<String> savedTopics =
          topicsRaw != null && topicsRaw.isNotEmpty
              ? (jsonDecode(topicsRaw) as List).map((e) => e.toString()).toSet()
              : state.subscribedTopics;

      final updatedItems = state.items
          .where((item) => !dismissedIds.contains(item.id))
          .map((item) => readIds.contains(item.id)
              ? item.copyWith(isRead: true)
              : item)
          .toList();

      state = state.copyWith(
        items: updatedItems,
        subscribedTopics: savedTopics,
        selectedTenantId:
            (tenantRaw != null && tenantRaw.isNotEmpty) ? tenantRaw : null,
        clearSelectedTenant: tenantRaw == null || tenantRaw.isEmpty,
        isLoaded: true,
      );
    } catch (_) {
      state = state.copyWith(isLoaded: true);
    }
  }

  Future<void> _persistReadState() async {
    final readIds = state.items
        .where((item) => item.isRead)
        .map((item) => item.id)
        .toList();
    await _database.saveSetting(_readIdsSettingKey, jsonEncode(readIds));
  }

  void selectFilter(NotificationFilterTab filter) {
    state = state.copyWith(selectedFilter: filter);
  }

  Future<void> selectTenant(String? churchId) async {
    if (churchId == null || churchId.isEmpty) {
      state = state.copyWith(clearSelectedTenant: true);
      await _database.saveSetting(_tenantSettingKey, '');
    } else {
      state = state.copyWith(selectedTenantId: churchId);
      await _database.saveSetting(_tenantSettingKey, churchId);
    }
  }

  Future<void> markAsRead(String id) async {
    state = state.copyWith(
      items: state.items
          .map((item) => item.id == id ? item.copyWith(isRead: true) : item)
          .toList(),
    );
    await _persistReadState();
  }

  Future<void> markAllAsRead() async {
    final targetTenant = state.selectedTenantId;
    state = state.copyWith(
      items: state.items.map((item) {
        if (targetTenant == null || item.churchId == targetTenant) {
          return item.copyWith(isRead: true);
        }
        return item;
      }).toList(),
    );
    await _persistReadState();
  }

  Future<void> dismissNotification(String id) async {
    state = state.copyWith(
      items: state.items.where((item) => item.id != id).toList(),
    );
    try {
      final raw = await _database.getSetting(_dismissedIdsSettingKey);
      final current = raw != null && raw.isNotEmpty
          ? (jsonDecode(raw) as List).map((e) => e.toString()).toSet()
          : <String>{};
      current.add(id);
      await _database.saveSetting(
          _dismissedIdsSettingKey, jsonEncode(current.toList()));
    } catch (_) {}
  }

  Future<void> toggleTopicSubscription(String topic) async {
    final updated = Set<String>.from(state.subscribedTopics);
    if (updated.contains(topic)) {
      updated.remove(topic);
    } else {
      updated.add(topic);
    }
    state = state.copyWith(subscribedTopics: updated);
    await _database.saveSetting(
        _topicsSettingKey, jsonEncode(updated.toList()));
  }
}

final notificationsProvider =
    StateNotifierProvider<NotificationsNotifier, NotificationsState>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return NotificationsNotifier(db);
});

final unreadNotificationsCountProvider = Provider<int>((ref) {
  final notifState = ref.watch(notificationsProvider);
  return notifState.unreadCountForTenant(notifState.selectedTenantId);
});
