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

          // Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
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
                    size: 20,
                    color: theme.colorScheme.primary,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            'Notificaciones',
                            style: GoogleFonts.inter(
                              fontWeight: FontWeight.w800,
                              fontSize: 16.5,
                            ),
                          ),
                          if (unreadCount > 0) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 7, vertical: 2),
                              decoration: BoxDecoration(
                                color: SanctuaryColors.sunOrange,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                '$unreadCount nuevas',
                                style: GoogleFonts.inter(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      Text(
                        'Avisos por iglesia, sede, célula y devocional',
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
                if (unreadCount > 0)
                  TextButton(
                    onPressed: () => notifier.markAllAsRead(),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text(
                      'Leer todo',
                      style: GoogleFonts.inter(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: SanctuaryColors.sunOrange,
                      ),
                    ),
                  ),
                IconButton(
                  icon: Icon(
                    _showTopicPreferences
                        ? LucideIcons.bell
                        : LucideIcons.slidersHorizontal,
                    size: 18,
                  ),
                  tooltip: _showTopicPreferences
                      ? 'Ver notificaciones'
                      : 'Preferencias por sede',
                  onPressed: () {
                    setState(() {
                      _showTopicPreferences = !_showTopicPreferences;
                    });
                  },
                ),
                IconButton(
                  icon: const Icon(LucideIcons.x, size: 20),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          // Multi-Tenant Church Switcher Strip
          SizedBox(
            height: 36,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              children: [
                _buildTenantChip(
                  context: context,
                  label: 'Todas mis iglesias',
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
                      label: tenant.sedeName != null
                          ? '${tenant.churchName} · ${tenant.sedeName}'
                          : tenant.churchName,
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

          const SizedBox(height: 10),

          if (!_showTopicPreferences) ...[
            // Category / Scope Filter Chips
            SizedBox(
              height: 32,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                children: [
                  _buildFilterChip(
                    context,
                    label: 'Todas',
                    selected: state.selectedFilter == NotificationFilterTab.all,
                    onTap: () => notifier.selectFilter(NotificationFilterTab.all),
                  ),
                  const SizedBox(width: 6),
                  _buildFilterChip(
                    context,
                    label: 'Sin leer',
                    selected:
                        state.selectedFilter == NotificationFilterTab.unread,
                    onTap: () =>
                        notifier.selectFilter(NotificationFilterTab.unread),
                  ),
                  const SizedBox(width: 6),
                  _buildFilterChip(
                    context,
                    label: 'Iglesia',
                    selected:
                        state.selectedFilter == NotificationFilterTab.general,
                    onTap: () =>
                        notifier.selectFilter(NotificationFilterTab.general),
                  ),
                  const SizedBox(width: 6),
                  _buildFilterChip(
                    context,
                    label: 'Sede / Célula',
                    selected: state.selectedFilter ==
                        NotificationFilterTab.localScope,
                    onTap: () => notifier
                        .selectFilter(NotificationFilterTab.localScope),
                  ),
                  const SizedBox(width: 6),
                  _buildFilterChip(
                    context,
                    label: 'Devocional',
                    selected: state.selectedFilter ==
                        NotificationFilterTab.devotional,
                    onTap: () => notifier
                        .selectFilter(NotificationFilterTab.devotional),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 10),
            Divider(height: 1, color: tokens.border),

            // Notification Feed
            Flexible(
              child: filtered.isEmpty
                  ? _buildEmptyState(context, tokens)
                  : ListView.separated(
                      shrinkWrap: true,
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                      itemCount: filtered.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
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
          ] else ...[
            Divider(height: 1, color: tokens.border),
            Flexible(
              child: _buildTopicPreferencesView(context, state, notifier, tokens),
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
                padding:
                    const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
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

  Widget _buildFilterChip(
    BuildContext context, {
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final theme = Theme.of(context);
    final tokens = context.sanctuaryTokens;

    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: selected
              ? SanctuaryColors.sunOrange.withValues(alpha: 0.14)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: selected ? SanctuaryColors.sunOrange : tokens.border,
          ),
        ),
        child: Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 11.5,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected
                ? SanctuaryColors.sunOrange
                : theme.colorScheme.onSurface.withValues(alpha: 0.78),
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
        child: const Icon(LucideIcons.trash2, color: Colors.redAccent, size: 20),
      ),
      child: Material(
        color: item.isRead ? tokens.surfaceElevated : theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: !item.isRead
                    ? SanctuaryColors.sunOrange.withValues(alpha: 0.45)
                    : tokens.border,
                width: !item.isRead ? 1.3 : 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top metadata row: Church Tenant + Scope + Time + Unread dot
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: categoryColor.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(categoryIcon, size: 14, color: categoryColor),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${item.churchName} · ${item.scopeLabel}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.inter(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: categoryColor,
                            ),
                          ),
                          Text(
                            '${item.senderName} • ${_formatRelativeTime(item.createdAt)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.inter(
                              fontSize: 10,
                              color: tokens.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (item.priority == NotificationPriority.high ||
                        item.priority == NotificationPriority.urgent)
                      Container(
                        margin: const EdgeInsets.only(right: 6),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: SanctuaryColors.sunOrange.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          'Importante',
                          style: GoogleFonts.inter(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800,
                            color: SanctuaryColors.sunOrange,
                          ),
                        ),
                      ),
                    if (!item.isRead)
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: SanctuaryColors.sunOrange,
                          shape: BoxShape.circle,
                        ),
                      ),
                  ],
                ),

                const SizedBox(height: 9),

                // Title
                Text(
                  item.title,
                  style: GoogleFonts.inter(
                    fontSize: 13.5,
                    fontWeight: item.isRead ? FontWeight.w600 : FontWeight.w800,
                    color: theme.colorScheme.onSurface,
                  ),
                ),

                const SizedBox(height: 4),

                // Body preview (full message opens on tap)
                Text(
                  item.body,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    height: 1.4,
                    color: tokens.textSecondary,
                  ),
                ),

                const SizedBox(height: 10),
                Row(
                  children: [
                    if (item.scriptureRef != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color:
                              SanctuaryColors.waveNavy.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(7),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              LucideIcons.bookOpen,
                              size: 12,
                              color: theme.colorScheme.primary,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              item.scriptureRef!,
                              style: GoogleFonts.inter(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: theme.colorScheme.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    const Spacer(),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Leer mensaje',
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: SanctuaryColors.sunOrange,
                          ),
                        ),
                        const SizedBox(width: 2),
                        const Icon(
                          LucideIcons.arrowRight,
                          size: 13,
                          color: SanctuaryColors.sunOrange,
                        ),
                      ],
                    ),
                  ],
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
    final topics = const [
      (
        id: 'church_all',
        title: 'Avisos Generales de la Iglesia',
        subtitle: 'Vigilias, cultos unidos y comunicados pastorales (Tenant)',
      ),
      (
        id: 'sede_central',
        title: 'Mi Sede / Campus Local',
        subtitle: 'Horarios, bautismos y actividades de tu sede asignada',
      ),
      (
        id: 'celula_betel',
        title: 'Mi Célula / Grupo Pequeño',
        subtitle: 'Guías semanales y avisos de tu líder celular',
      ),
      (
        id: 'annex_norte',
        title: 'Anexos & Red de Iglesias',
        subtitle: 'Avisos de otras sedes o congregaciones asociadas',
      ),
      (
        id: 'daily_devotional',
        title: 'Devocional y Versículo Diario',
        subtitle: 'Recordatorio matutino de lectura bíblica',
      ),
    ];

    return ListView(
      shrinkWrap: true,
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: SanctuaryColors.waveNavy.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: tokens.border),
          ),
          child: Row(
            children: [
              Icon(LucideIcons.shieldCheck,
                  size: 18, color: theme.colorScheme.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Suscripción segmentada multi-tenant (FCM Topics): elige qué niveles jerárquicos de tu iglesia pueden enviarte notificaciones.',
                  style: GoogleFonts.inter(
                    fontSize: 11.5,
                    height: 1.4,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        ...topics.map((topic) {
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
              subtitle: Text(
                topic.subtitle,
                style: GoogleFonts.inter(
                  fontSize: 11,
                  color: tokens.textSecondary,
                ),
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildEmptyState(
      BuildContext context, SanctuaryThemeExtension tokens) {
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
              LucideIcons.checkCircle2,
              size: 28,
              color: SanctuaryColors.emeraldGreen,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Todo al día',
            style: GoogleFonts.inter(
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'No tienes notificaciones pendientes en esta categoría o congregación.',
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
