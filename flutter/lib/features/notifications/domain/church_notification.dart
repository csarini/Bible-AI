/// Multi-tenant notification scope within a church organization hierarchy.
/// Mirrors the backend RBAC / FCM topic structure:
/// Iglesia (Tenant) -> Sede (Campus) -> Anexo (Branch) -> Célula (Small Group).
enum NotificationScope {
  general,
  sede,
  anexo,
  celula,
  ministry,
  personal,
}

/// Functional category of the notification for filtering, icons, and badges.
enum NotificationCategory {
  announcement,
  event,
  devotional,
  cellGroup,
  membership,
}

/// Delivery & visual urgency priority.
enum NotificationPriority {
  normal,
  high,
  urgent,
}

/// Represents a church tenant / campus context subscribed by the user
/// in a multi-tenant Bible deployment.
class TenantChurchContext {
  final String churchId;
  final String churchName;
  final String? sedeId;
  final String? sedeName;
  final String? celulaName;
  final String roleBadge;
  final int accentColorValue;

  const TenantChurchContext({
    required this.churchId,
    required this.churchName,
    this.sedeId,
    this.sedeName,
    this.celulaName,
    this.roleBadge = 'Miembro',
    this.accentColorValue = 0xFF0B2B68,
  });

  factory TenantChurchContext.fromJson(Map<String, dynamic> json) {
    return TenantChurchContext(
      churchId: json['church_id'] as String? ?? json['churchId'] as String? ?? '',
      churchName: json['church_name'] as String? ?? json['churchName'] as String? ?? '',
      sedeId: json['sede_id'] as String? ?? json['sedeId'] as String?,
      sedeName: json['sede_name'] as String? ?? json['sedeName'] as String?,
      celulaName: json['celula_name'] as String? ?? json['celulaName'] as String?,
      roleBadge: json['role_badge'] as String? ?? json['roleBadge'] as String? ?? 'Miembro',
      accentColorValue: json['accent_color'] as int? ?? 0xFF0B2B68,
    );
  }

  Map<String, dynamic> toJson() => {
        'church_id': churchId,
        'church_name': churchName,
        'sede_id': sedeId,
        'sede_name': sedeName,
        'celula_name': celulaName,
        'role_badge': roleBadge,
        'accent_color': accentColorValue,
      };
}

/// Production multi-tenant notification model designed for FCM Push,
/// REST sync (`/api/v1/notifications`), and local Drift SQLite caching.
class ChurchNotification {
  final String id;
  final String churchId;
  final String churchName;
  final String? sedeId;
  final String? sedeName;
  final String? annexId;
  final String? celulaId;
  final NotificationScope scope;
  final NotificationCategory category;
  final NotificationPriority priority;
  final String targetTopic;
  final String title;
  final String body;
  final String senderName;
  final String senderRole;
  final String? deepLink;
  final String? scriptureRef;
  final String? bookId;
  final int? chapter;
  final int? verse;
  final int? targetTabIndex;
  final DateTime createdAt;
  final bool isRead;
  final bool isPinned;

  const ChurchNotification({
    required this.id,
    required this.churchId,
    required this.churchName,
    this.sedeId,
    this.sedeName,
    this.annexId,
    this.celulaId,
    required this.scope,
    required this.category,
    this.priority = NotificationPriority.normal,
    required this.targetTopic,
    required this.title,
    required this.body,
    required this.senderName,
    this.senderRole = 'Equipo Pastoral',
    this.deepLink,
    this.scriptureRef,
    this.bookId,
    this.chapter,
    this.verse,
    this.targetTabIndex,
    required this.createdAt,
    this.isRead = false,
    this.isPinned = false,
  });

  String get scopeLabel {
    if (sedeName != null && sedeName!.trim().isNotEmpty) {
      return sedeName!;
    }
    switch (scope) {
      case NotificationScope.general:
        return 'Toda la Iglesia';
      case NotificationScope.sede:
        return 'Sede';
      case NotificationScope.anexo:
        return 'Anexo';
      case NotificationScope.celula:
        return 'Mi Célula';
      case NotificationScope.ministry:
        return 'Ministerio';
      case NotificationScope.personal:
        return 'Devocional';
    }
  }

  String get categoryLabel {
    switch (category) {
      case NotificationCategory.announcement:
        return 'Aviso Pastoral';
      case NotificationCategory.event:
        return 'Evento';
      case NotificationCategory.devotional:
        return 'Devocional';
      case NotificationCategory.cellGroup:
        return 'Célula';
      case NotificationCategory.membership:
        return 'Membresía';
    }
  }

  ChurchNotification copyWith({
    bool? isRead,
    bool? isPinned,
  }) {
    return ChurchNotification(
      id: id,
      churchId: churchId,
      churchName: churchName,
      sedeId: sedeId,
      sedeName: sedeName,
      annexId: annexId,
      celulaId: celulaId,
      scope: scope,
      category: category,
      priority: priority,
      targetTopic: targetTopic,
      title: title,
      body: body,
      senderName: senderName,
      senderRole: senderRole,
      deepLink: deepLink,
      scriptureRef: scriptureRef,
      bookId: bookId,
      chapter: chapter,
      verse: verse,
      targetTabIndex: targetTabIndex,
      createdAt: createdAt,
      isRead: isRead ?? this.isRead,
      isPinned: isPinned ?? this.isPinned,
    );
  }

  factory ChurchNotification.fromJson(Map<String, dynamic> json) {
    return ChurchNotification(
      id: json['id'] as String? ?? '',
      churchId: json['church_id'] as String? ?? json['churchId'] as String? ?? 'global',
      churchName: json['church_name'] as String? ?? json['churchName'] as String? ?? 'Santuario Digital',
      sedeId: json['sede_id'] as String? ?? json['sedeId'] as String?,
      sedeName: json['sede_name'] as String? ?? json['sedeName'] as String?,
      annexId: json['annex_id'] as String? ?? json['annexId'] as String?,
      celulaId: json['celula_id'] as String? ?? json['celulaId'] as String?,
      scope: NotificationScope.values.firstWhere(
        (e) => e.name == (json['scope'] as String? ?? 'general'),
        orElse: () => NotificationScope.general,
      ),
      category: NotificationCategory.values.firstWhere(
        (e) => e.name == (json['category'] as String? ?? 'announcement'),
        orElse: () => NotificationCategory.announcement,
      ),
      priority: NotificationPriority.values.firstWhere(
        (e) => e.name == (json['priority'] as String? ?? 'normal'),
        orElse: () => NotificationPriority.normal,
      ),
      targetTopic: json['target_topic'] as String? ?? json['targetTopic'] as String? ?? 'church_all',
      title: json['title'] as String? ?? '',
      body: json['body'] as String? ?? '',
      senderName: json['sender_name'] as String? ?? json['senderName'] as String? ?? 'Administración',
      senderRole: json['sender_role'] as String? ?? json['senderRole'] as String? ?? 'Equipo Pastoral',
      deepLink: json['deep_link'] as String? ?? json['deepLink'] as String?,
      scriptureRef: json['scripture_ref'] as String? ?? json['scriptureRef'] as String?,
      bookId: json['book_id'] as String? ?? json['bookId'] as String?,
      chapter: json['chapter'] as int?,
      verse: json['verse'] as int?,
      targetTabIndex: json['target_tab_index'] as int? ?? json['targetTabIndex'] as int?,
      createdAt: DateTime.tryParse(
            json['created_at'] as String? ?? json['createdAt'] as String? ?? '',
          ) ??
          DateTime.now(),
      isRead: json['is_read'] as bool? ?? json['isRead'] as bool? ?? false,
      isPinned: json['is_pinned'] as bool? ?? json['isPinned'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'church_id': churchId,
        'church_name': churchName,
        'sede_id': sedeId,
        'sede_name': sedeName,
        'annex_id': annexId,
        'celula_id': celulaId,
        'scope': scope.name,
        'category': category.name,
        'priority': priority.name,
        'target_topic': targetTopic,
        'title': title,
        'body': body,
        'sender_name': senderName,
        'sender_role': senderRole,
        'deep_link': deepLink,
        'scripture_ref': scriptureRef,
        'book_id': bookId,
        'chapter': chapter,
        'verse': verse,
        'target_tab_index': targetTabIndex,
        'created_at': createdAt.toIso8601String(),
        'is_read': isRead,
        'is_pinned': isPinned,
      };
}

/// Dynamic notification topic/channel preference returned by the backend
/// for segmented multi-tenant push delivery (FCM Topics).
class NotificationTopicPreference {
  final String id;
  final String title;
  final String? subtitle;
  final String? churchId;
  final bool isEnabled;

  const NotificationTopicPreference({
    required this.id,
    required this.title,
    this.subtitle,
    this.churchId,
    this.isEnabled = true,
  });

  NotificationTopicPreference copyWith({
    bool? isEnabled,
  }) {
    return NotificationTopicPreference(
      id: id,
      title: title,
      subtitle: subtitle,
      churchId: churchId,
      isEnabled: isEnabled ?? this.isEnabled,
    );
  }

  factory NotificationTopicPreference.fromJson(Map<String, dynamic> json) {
    return NotificationTopicPreference(
      id: json['id'] as String? ?? json['topic'] as String? ?? '',
      title: json['title'] as String? ?? json['name'] as String? ?? '',
      subtitle: json['subtitle'] as String? ?? json['description'] as String?,
      churchId: json['church_id'] as String? ?? json['churchId'] as String?,
      isEnabled: json['is_enabled'] as bool? ??
          json['isEnabled'] as bool? ??
          json['subscribed'] as bool? ??
          true,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'subtitle': subtitle,
        'church_id': churchId,
        'is_enabled': isEnabled,
      };
}

/// Normalized API response payload for multi-tenant notification synchronization.
class NotificationsFeedResponse {
  final List<TenantChurchContext> tenants;
  final List<ChurchNotification> notifications;
  final List<NotificationTopicPreference> topicPreferences;
  final String? nextCursor;

  const NotificationsFeedResponse({
    this.tenants = const [],
    this.notifications = const [],
    this.topicPreferences = const [],
    this.nextCursor,
  });

  factory NotificationsFeedResponse.fromJson(Map<String, dynamic> json) {
    final dynamic rawData = json['data'];
    final Map<String, dynamic> payload =
        rawData is Map<String, dynamic> ? rawData : json;

    final rawTenants = payload['tenants'] as List<dynamic>? ??
        payload['churches'] as List<dynamic>? ??
        const [];
    final rawNotifications = payload['notifications'] as List<dynamic>? ??
        payload['items'] as List<dynamic>? ??
        const [];
    final rawTopics = payload['topic_preferences'] as List<dynamic>? ??
        payload['topicPreferences'] as List<dynamic>? ??
        payload['topics'] as List<dynamic>? ??
        const [];

    return NotificationsFeedResponse(
      tenants: rawTenants
          .whereType<Map<String, dynamic>>()
          .map(TenantChurchContext.fromJson)
          .toList(),
      notifications: rawNotifications
          .whereType<Map<String, dynamic>>()
          .map(ChurchNotification.fromJson)
          .toList(),
      topicPreferences: rawTopics
          .whereType<Map<String, dynamic>>()
          .map(NotificationTopicPreference.fromJson)
          .toList(),
      nextCursor: payload['next_cursor'] as String? ??
          payload['nextCursor'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'tenants': tenants.map((t) => t.toJson()).toList(),
        'notifications': notifications.map((n) => n.toJson()).toList(),
        'topic_preferences': topicPreferences.map((p) => p.toJson()).toList(),
        'next_cursor': nextCursor,
      };
}

