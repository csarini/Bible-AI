import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/theme/sanctuary_colors.dart';
import '../../../../core/theme/sanctuary_theme.dart';
import '../../domain/church_notification.dart';
import '../state/notifications_provider.dart';
import '../views/sanctuary_notification_detail_view.dart';

/// Multi-tenant Notification Center bottom sheet synchronized with
/// Light, Sepia, and Dark Sanctuary themes.
class SanctuaryNotificationsSheet extends ConsumerStatefulWidget {
  const SanctuaryNotificationsSheet({super.key});

  static void show(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const SanctuaryNotificationsSheet(),
    );
  }

  @override
  ConsumerState<SanctuaryNotificationsSheet> createState() =>
      _SanctuaryNotificationsSheetState();
}

class _SanctuaryNotificationsSheetState
    extends ConsumerState<SanctuaryNotificationsSheet> {
  bool _showTopicPreferences = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = context.sanctuaryTokens;
    final state = ref.watch(notificationsProvider);
    final notifier = ref.read(notificationsProvider.notifier);
    final filtered = state.filteredItems;
    final unreadCount = state.unreadCountForTenant(state.selectedTenantId);

    final double systemBottomPadding = MediaQuery.of(context).padding.bottom;
    final double finalBottomPadding =
        (systemBottomPadding > 0 ? systemBottomPadding : 16.0) + 16.0;
    final double maxHeight = MediaQuery.of(context).size.height * 0.86;

    return Container(
      constraints: BoxConstraints(maxHeight: maxHeight),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(
        top: 12,
        bottom: finalBottomPadding,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle bar
          Center(
            child: Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 14),
              decoration: BoxDecoration(
                color: Colors.grey.shade400,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),

          // Header (compact, icon-only action controls)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: SanctuaryColors.waveNavy.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    LucideIcons.bell,
                    size: 19,
                    color: theme.colorScheme.primary,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Row(
                    children: [
                      Flexible(
                        child: Text(
                          'Notificaciones',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.inter(
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                          ),
                        ),
                      ),
                      if (unreadCount > 0) ...[
                        const SizedBox(width: 7),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: SanctuaryColors.sunOrange,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '$unreadCount',
                            style: GoogleFonts.inter(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (state.isApiConfigured)
                  IconButton(
                    icon: const Icon(LucideIcons.refreshCw, size: 18),
                    visualDensity: VisualDensity.compact,
                    tooltip: 'Sincronizar',
                    onPressed: state.isSyncing ? null : () => notifier.refresh(),
                  ),
                if (unreadCount > 0)
                  IconButton(
                    icon: const Icon(
                      LucideIcons.checkCircle2,
                      size: 19,
                      color: SanctuaryColors.sunOrange,
                    ),
                    visualDensity: VisualDensity.compact,
                    tooltip: 'Marcar todo como leído',
                    onPressed: () => notifier.markAllAsRead(),
                  ),
                IconButton(
                  icon: Icon(
                    _showTopicPreferences
                        ? LucideIcons.bell
                        : LucideIcons.slidersHorizontal,
                    size: 19,
                  ),
                  visualDensity: VisualDensity.compact,
                  tooltip: _showTopicPreferences
                      ? 'Ver notificaciones'
                      : 'Preferencias',
                  onPressed: () {
                    setState(() {
                      _showTopicPreferences = !_showTopicPreferences;
                    });
                  },
                ),
                IconButton(
                  icon: const Icon(LucideIcons.x, size: 19),
                  visualDensity: VisualDensity.compact,
                  tooltip: 'Cerrar',
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),

          if (state.isSyncing)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: LinearProgressIndicator(
                minHeight: 2,
                color: SanctuaryColors.sunOrange,
              ),
            ),

          if (state.errorMessage != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.redAccent.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: Colors.redAccent.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      LucideIcons.bell,
                      size: 15,
                      color: Colors.redAccent,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        state.errorMessage!,
                        style: GoogleFonts.inter(
                          fontSize: 11.5,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(LucideIcons.refreshCw, size: 15),
                      visualDensity: VisualDensity.compact,
                      tooltip: 'Reintentar',
                      onPressed: () => notifier.refresh(),
                    ),
                  ],
                ),
              ),
            ),

          // Multi-Tenant Church Switcher Strip (rendered once tenants arrive from API)
          if (state.tenants.isNotEmpty) ...[
            const SizedBox(height: 10),
            SizedBox(
              height: 34,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  _buildTenantChip(
                    context: context,
                    label: 'Todas',
                    count: state.totalUnreadCount,
                    isSelected: state.selectedTenantId == null,
                    accentColor: SanctuaryColors.waveNavy,
                    onTap: () => notifier.selectTenant(null),
                  ),
                  const SizedBox(width: 8),
                  ...state.tenants.map((tenant) {
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: _buildTenantChip(
                        context: context,
                        label: tenant.churchName,
                        count: state.unreadCountForTenant(tenant.churchId),
                        isSelected: state.selectedTenantId == tenant.churchId,
                        accentColor: Color(tenant.accentColorValue),
                        onTap: () => notifier.selectTenant(tenant.churchId),
                      ),
                    );
                  }),
                ],
              ),
            ),
          ],

          const SizedBox(height: 10),

          if (!_showTopicPreferences) ...[
            // Icon-Only Filter Strip
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: tokens.surfaceElevated,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: tokens.border),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _buildIconFilterButton(
                        context,
                        icon: LucideIcons.layoutGrid,
                        tooltip: 'Todas',
                        selected:
                            state.selectedFilter == NotificationFilterTab.all,
                        onTap: () =>
                            notifier.selectFilter(NotificationFilterTab.all),
                      ),
                    ),
                    Expanded(
                      child: _buildIconFilterButton(
                        context,
                        icon: LucideIcons.bell,
                        tooltip: 'Sin leer',
                        selected: state.selectedFilter ==
                            NotificationFilterTab.unread,
                        showDot: unreadCount > 0,
                        onTap: () =>
                            notifier.selectFilter(NotificationFilterTab.unread),
                      ),
                    ),
                    Expanded(
                      child: _buildIconFilterButton(
                        context,
                        icon: LucideIcons.church,
                        tooltip: 'Iglesia',
                        selected: state.selectedFilter ==
                            NotificationFilterTab.general,
                        onTap: () => notifier
                            .selectFilter(NotificationFilterTab.general),
                      ),
                    ),
                    Expanded(
                      child: _buildIconFilterButton(
                        context,
                        icon: LucideIcons.users,
                        tooltip: 'Sede / Célula',
                        selected: state.selectedFilter ==
                            NotificationFilterTab.localScope,
                        onTap: () => notifier
                            .selectFilter(NotificationFilterTab.localScope),
                      ),
                    ),
                    Expanded(
                      child: _buildIconFilterButton(
                        context,
                        icon: LucideIcons.bookOpen,
                        tooltip: 'Devocional',
                        selected: state.selectedFilter ==
                            NotificationFilterTab.devotional,
                        onTap: () => notifier
                            .selectFilter(NotificationFilterTab.devotional),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 10),
            Divider(height: 1, color: tokens.border),

            // Notification Feed
            Flexible(
              child: filtered.isEmpty
                  ? _buildEmptyState(context, tokens, state)
                  : RefreshIndicator(
                      onRefresh: () => notifier.refresh(),
                      child: ListView.separated(
                        shrinkWrap: true,
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                        itemCount: filtered.length +
                            (state.nextCursor != null ? 1 : 0),
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          if (index >= filtered.length) {
                            return Center(
                              child: IconButton(
                                icon: const Icon(LucideIcons.refreshCw, size: 18),
                                tooltip: 'Cargar más',
                                onPressed: () => notifier.loadMore(),
                              ),
                            );
                          }
                          final item = filtered[index];
                          return _buildNotificationCard(
                            context,
                            item: item,
                            tokens: tokens,
                            onTap: () => _handleNotificationTap(item),
                            onDismiss: () =>
                                notifier.dismissNotification(item.id),
                          );
                        },
                      ),
                    ),
            ),
          ] else ...[
            Divider(height: 1, color: tokens.border),
            Flexible(
              child:
                  _buildTopicPreferencesView(context, state, notifier, tokens),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTenantChip({
    required BuildContext context,
    required String label,
    required int count,
    required bool isSelected,
    required Color accentColor,
    required VoidCallback onTap,
  }) {
    final theme = Theme.of(context);
    final tokens = context.sanctuaryTokens;

    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? accentColor : tokens.surfaceElevated,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected ? accentColor : tokens.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              LucideIcons.church,
              size: 13,
              color: isSelected ? Colors.white : accentColor,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: isSelected ? Colors.white : theme.colorScheme.onSurface,
              ),
            ),
            if (count > 0) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: BoxDecoration(
                  color: isSelected
                      ? Colors.white.withValues(alpha: 0.22)
                      : SanctuaryColors.sunOrange.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '$count',
                  style: GoogleFonts.inter(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color:
                        isSelected ? Colors.white : SanctuaryColors.sunOrange,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildIconFilterButton(
    BuildContext context, {
    required IconData icon,
    required String tooltip,
    required bool selected,
    bool showDot = false,
    required VoidCallback onTap,
  }) {
    final theme = Theme.of(context);

    return Tooltip(
      message: tooltip,
      child: InkWell(
        borderRadius: BorderRadius.circular(9),
        onTap: onTap,
        child: Container(
          height: 34,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? SanctuaryColors.sunOrange : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Icon(
                icon,
                size: 17,
                color: selected
                    ? Colors.white
                    : theme.colorScheme.onSurface.withValues(alpha: 0.7),
              ),
              if (showDot)
                Positioned(
                  right: -3,
                  top: -2,
                  child: Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color:
                          selected ? Colors.white : SanctuaryColors.sunOrange,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNotificationCard(
    BuildContext context, {
    required ChurchNotification item,
    required SanctuaryThemeExtension tokens,
    required VoidCallback onTap,
    required VoidCallback onDismiss,
  }) {
    final theme = Theme.of(context);
    final categoryColor = _categoryColor(item.category);
    final categoryIcon = _categoryIcon(item.category);

    return Dismissible(
      key: ValueKey(item.id),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => onDismiss(),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 18),
        decoration: BoxDecoration(
          color: Colors.redAccent.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(14),
        ),
        child:
            const Icon(LucideIcons.trash2, color: Colors.redAccent, size: 20),
      ),
      child: Material(
        color: item.isRead ? tokens.surfaceElevated : theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: !item.isRead
                    ? SanctuaryColors.sunOrange.withValues(alpha: 0.45)
                    : tokens.border,
                width: !item.isRead ? 1.3 : 1,
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Category Icon Container
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(9),
                      decoration: BoxDecoration(
                        color: categoryColor.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Icon(categoryIcon, size: 17, color: categoryColor),
                    ),
                    if (!item.isRead)
                      Positioned(
                        right: -2,
                        top: -2,
                        child: Container(
                          width: 9,
                          height: 9,
                          decoration: BoxDecoration(
                            color: SanctuaryColors.sunOrange,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: theme.colorScheme.surface,
                              width: 1.5,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(width: 11),
                // Compact Title + 1-line Snippet + Minimal Metadata
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              item.scopeLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.inter(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: categoryColor,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          if (item.priority == NotificationPriority.high ||
                              item.priority == NotificationPriority.urgent)
                            const Padding(
                              padding: EdgeInsets.only(right: 5),
                              child: Icon(
                                LucideIcons.flame,
                                size: 12,
                                color: SanctuaryColors.sunOrange,
                              ),
                            ),
                          Text(
                            _formatRelativeTime(item.createdAt),
                            style: GoogleFonts.inter(
                              fontSize: 10,
                              color: tokens.textSecondary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        item.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                          fontSize: 13.5,
                          fontWeight:
                              item.isRead ? FontWeight.w600 : FontWeight.w800,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        item.body.replaceAll('\n', ' '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                          fontSize: 11.5,
                          color: tokens.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  LucideIcons.chevronRight,
                  size: 16,
                  color: tokens.textSecondary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTopicPreferencesView(
    BuildContext context,
    NotificationsState state,
    NotificationsNotifier notifier,
    SanctuaryThemeExtension tokens,
  ) {
    final theme = Theme.of(context);
    final topics = state.topicPreferences;

    if (topics.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: tokens.surfaceElevated,
                shape: BoxShape.circle,
              ),
              child: Icon(
                LucideIcons.slidersHorizontal,
                size: 26,
                color: theme.colorScheme.primary,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Sin canales configurados',
              style: GoogleFonts.inter(
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Los canales de tu congregación se cargarán al conectar con la API.',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: 12,
                color: tokens.textSecondary,
              ),
            ),
          ],
        ),
      );
    }

    return ListView(
      shrinkWrap: true,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      children: topics.map((topic) {
        final enabled = state.subscribedTopics.contains(topic.id);
        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          decoration: BoxDecoration(
            color: tokens.surfaceElevated,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: tokens.border),
          ),
          child: SwitchListTile.adaptive(
            dense: true,
            value: enabled,
            activeTrackColor: SanctuaryColors.sunOrange,
            onChanged: (_) => notifier.toggleTopicSubscription(topic.id),
            title: Text(
              topic.title,
              style: GoogleFonts.inter(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            subtitle: topic.subtitle != null && topic.subtitle!.isNotEmpty
                ? Text(
                    topic.subtitle!,
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      color: tokens.textSecondary,
                    ),
                  )
                : null,
          ),
        );
      }).toList(),
    );
  }

  Widget _buildEmptyState(
    BuildContext context,
    SanctuaryThemeExtension tokens,
    NotificationsState state,
  ) {
    final bool hasAnyNotifications = state.items.isNotEmpty;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: tokens.surfaceElevated,
              shape: BoxShape.circle,
            ),
            child: Icon(
              hasAnyNotifications
                  ? LucideIcons.checkCircle2
                  : LucideIcons.bell,
              size: 28,
              color: hasAnyNotifications
                  ? SanctuaryColors.emeraldGreen
                  : Theme.of(context).colorScheme.primary,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            hasAnyNotifications ? 'Sin resultados' : 'Sin notificaciones',
            style: GoogleFonts.inter(
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            hasAnyNotifications
                ? 'No hay mensajes en este filtro.'
                : 'Los avisos aparecerán aquí cuando se conecten con el servidor.',
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: 12,
              color: tokens.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _handleNotificationTap(ChurchNotification item) async {
    await ref.read(notificationsProvider.notifier).markAsRead(item.id);
    if (!mounted) return;

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => SanctuaryNotificationDetailView(
          notification: item.copyWith(isRead: true),
        ),
      ),
    );
  }

  Color _categoryColor(NotificationCategory category) {
    switch (category) {
      case NotificationCategory.announcement:
        return SanctuaryColors.waveNavy;
      case NotificationCategory.event:
        return SanctuaryColors.sunOrange;
      case NotificationCategory.devotional:
        return SanctuaryColors.emeraldGreen;
      case NotificationCategory.cellGroup:
        return SanctuaryColors.brandPurple;
      case NotificationCategory.membership:
        return SanctuaryColors.cyanAccent;
    }
  }

  IconData _categoryIcon(NotificationCategory category) {
    switch (category) {
      case NotificationCategory.announcement:
        return LucideIcons.church;
      case NotificationCategory.event:
        return LucideIcons.calendar;
      case NotificationCategory.devotional:
        return LucideIcons.bookOpen;
      case NotificationCategory.cellGroup:
        return LucideIcons.users;
      case NotificationCategory.membership:
        return LucideIcons.shieldCheck;
    }
  }

  String _formatRelativeTime(DateTime dateTime) {
    final diff = DateTime.now().difference(dateTime);
    if (diff.inMinutes < 1) return 'Ahora';
    if (diff.inMinutes < 60) return 'Hace ${diff.inMinutes} min';
    if (diff.inHours < 24) return 'Hace ${diff.inHours} h';
    if (diff.inDays == 1) return 'Ayer';
    return 'Hace ${diff.inDays} días';
  }
}
