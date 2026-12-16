import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/providers/app_settings_providers.dart';
import '../../../../core/theme/sanctuary_colors.dart';
import '../../../../core/theme/sanctuary_theme.dart';
import '../../../shell/presentation/views/sanctuary_main_shell.dart';
import '../../domain/church_notification.dart';
import '../state/notifications_provider.dart';

/// Full-screen detail view displaying the complete multi-tenant notification
/// message, sender metadata, church/campus/cell scope, and scripture deep-link.
class SanctuaryNotificationDetailView extends ConsumerWidget {
  final ChurchNotification notification;

  const SanctuaryNotificationDetailView({
    super.key,
    required this.notification,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final tokens = context.sanctuaryTokens;
    final categoryColor = _categoryColor(notification.category);
    final categoryIcon = _categoryIcon(notification.category);
    final double bottomInset = MediaQuery.of(context).padding.bottom;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(LucideIcons.arrowLeft),
          tooltip: 'Volver',
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          notification.categoryLabel,
          style: GoogleFonts.inter(
            fontWeight: FontWeight.w700,
            fontSize: 16.5,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(LucideIcons.trash2, size: 19),
            tooltip: 'Eliminar notificación',
            onPressed: () async {
              await ref
                  .read(notificationsProvider.notifier)
                  .dismissNotification(notification.id);
              if (context.mounted) {
                Navigator.of(context).pop();
              }
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          20,
          14,
          20,
          (bottomInset > 0 ? bottomInset : 16) + 24,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Multi-tenant Church + Scope Header Strip
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              decoration: BoxDecoration(
                color: categoryColor.withValues(alpha: 0.09),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: categoryColor.withValues(alpha: 0.25),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: categoryColor.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(categoryIcon, size: 18, color: categoryColor),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          notification.churchName,
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Alcance: ${notification.scopeLabel}',
                          style: GoogleFonts.inter(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: categoryColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (notification.priority == NotificationPriority.high ||
                      notification.priority == NotificationPriority.urgent)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: SanctuaryColors.sunOrange,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        notification.priority == NotificationPriority.urgent
                            ? 'Urgente'
                            : 'Importante',
                        style: GoogleFonts.inter(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Full Notification Title
            Text(
              notification.title,
              style: GoogleFonts.inter(
                fontSize: 21,
                fontWeight: FontWeight.w800,
                height: 1.28,
                color: theme.colorScheme.onSurface,
              ),
            ),

            const SizedBox(height: 14),

            // Sender & Date Metadata Row
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: tokens.surfaceElevated,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: tokens.border),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor:
                        SanctuaryColors.waveNavy.withValues(alpha: 0.14),
                    child: Icon(
                      LucideIcons.user,
                      size: 17,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          notification.senderName,
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                        Text(
                          '${notification.senderRole} · ${_formatFullDate(notification.createdAt)}',
                          style: GoogleFonts.inter(
                            fontSize: 11.5,
                            color: tokens.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Complete Message Body (Selectable & Unclipped)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: tokens.border),
              ),
              child: SelectableText(
                notification.body,
                style: GoogleFonts.inter(
                  fontSize: 15,
                  height: 1.65,
                  color: theme.colorScheme.onSurface,
                ),
              ),
            ),

            // Scripture or Section Action Card
            if (notification.bookId != null &&
                notification.chapter != null) ...[
              const SizedBox(height: 20),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: SanctuaryColors.waveNavy.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: SanctuaryColors.waveNavy.withValues(alpha: 0.2),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          LucideIcons.bookOpen,
                          size: 18,
                          color: theme.colorScheme.primary,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Pasaje bíblico vinculado',
                          style: GoogleFonts.inter(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                      ],
                    ),
                    if (notification.scriptureRef != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        notification.scriptureRef!,
                        style: GoogleFonts.literata(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: () {
                          ref.read(appSelectedBookProvider.notifier).state =
                              notification.bookId!;
                          ref.read(appSelectedChapterProvider.notifier).state =
                              notification.chapter!;
                          ref.read(appSelectedVerseProvider.notifier).state =
                              null;
                          if (notification.verse != null) {
                            ref.read(appSelectedVerseProvider.notifier).state =
                                notification.verse;
                          }
                          // Pop detail view and notifications bottom sheet
                          Navigator.of(context)
                            ..pop()
                            ..pop();
                          ref.read(selectedTabProvider.notifier).state = 1;
                        },
                        style: FilledButton.styleFrom(
                          backgroundColor: SanctuaryColors.sunOrange,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: const Icon(LucideIcons.bookOpen, size: 17),
                        label: Text(
                          'Leer ${notification.scriptureRef ?? "pasaje"} en la Biblia',
                          style: GoogleFonts.inter(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ] else if (notification.targetTabIndex != null) ...[
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () {
                    Navigator.of(context)
                      ..pop()
                      ..pop();
                    ref.read(selectedTabProvider.notifier).state =
                        notification.targetTabIndex!;
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: SanctuaryColors.waveNavy,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(LucideIcons.arrowRight, size: 17),
                  label: Text(
                    'Ir a la sección correspondiente',
                    style: GoogleFonts.inter(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ],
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

  String _formatFullDate(DateTime dateTime) {
    const months = [
      'ene',
      'feb',
      'mar',
      'abr',
      'may',
      'jun',
      'jul',
      'ago',
      'sep',
      'oct',
      'nov',
      'dic',
    ];
    final day = dateTime.day.toString().padLeft(2, '0');
    final month = months[dateTime.month - 1];
    final hour = dateTime.hour.toString().padLeft(2, '0');
    final min = dateTime.minute.toString().padLeft(2, '0');
    return '$day $month ${dateTime.year} · $hour:$min';
  }
}
