import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/theme/sanctuary_colors.dart';
import '../state/notifications_provider.dart';
import 'sanctuary_notifications_sheet.dart';

/// Reusable AppBar bell icon with dynamic unread badge positioned right next to
/// the Settings button across Sanctuary views.
class NotificationsBellButton extends ConsumerWidget {
  const NotificationsBellButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unreadCount = ref.watch(unreadNotificationsCountProvider);

    return IconButton(
      tooltip: 'Notificaciones',
      onPressed: () => SanctuaryNotificationsSheet.show(context),
      icon: Badge(
        isLabelVisible: unreadCount > 0,
        backgroundColor: SanctuaryColors.sunOrange,
        label: Text(
          unreadCount > 9 ? '9+' : '$unreadCount',
          style: GoogleFonts.inter(
            fontSize: 9.5,
            fontWeight: FontWeight.w800,
            color: Colors.white,
          ),
        ),
        child: const Icon(LucideIcons.bell),
      ),
    );
  }
}
