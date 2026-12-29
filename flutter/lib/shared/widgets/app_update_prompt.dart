import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:in_app_update_flutter/in_app_update_flutter.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/services/version_service.dart';
import '../../core/theme/sanctuary_colors.dart';
import '../../core/theme/sanctuary_theme.dart';

/// Coordinates non-blocking native in-app update prompts on Android (Google Play)
/// and iOS (App Store via StoreKit) using `in_app_update_flutter`.
///
/// Offline or outside store installs fail silently on startup so Bible reading
/// is never interrupted.
class AppUpdatePrompt {
  AppUpdatePrompt._();

  static final VersionService _service = VersionService();
  static StreamSubscription<InstallStateAndroid>? _androidInstallSub;
  static bool _hasCheckedOnStartup = false;
  static bool _isPromptOpen = false;
  static int? _dismissedVersionCode;
  static String? _dismissedStoreVersion;

  static String get _storeName =>
      VersionService.isIosStoreSupported ? 'App Store' : 'Google Play Store';

  /// Silently checks Google Play / App Store after the first frame (once per session).
  static Future<void> checkOnStartup(BuildContext context) async {
    if (!VersionService.isStoreSupported || _hasCheckedOnStartup) {
      return;
    }
    _hasCheckedOnStartup = true;

    await Future<void>.delayed(const Duration(milliseconds: 1200));
    if (!context.mounted) return;

    final result = await _service.check();
    if (!context.mounted || !result.hasActionableUpdate) return;

    if (result.isUpdateDownloaded) {
      _showRestartToInstallSnackBar(context);
      return;
    }

    if (VersionService.isAndroidStoreSupported &&
        result.availableVersionCode != null &&
        result.availableVersionCode == _dismissedVersionCode &&
        !result.isBlocked) {
      return;
    }

    if (VersionService.isIosStoreSupported &&
        result.latestVersion != null &&
        result.latestVersion == _dismissedStoreVersion &&
        !result.isBlocked) {
      return;
    }

    await _showUpdateDialog(context, result);
  }

  /// Checks if an Android flexible update finished downloading while paused.
  static Future<void> checkPendingInstallOnResume(BuildContext context) async {
    if (!VersionService.isAndroidStoreSupported) return;
    final downloaded = await _service.isFlexibleUpdateDownloaded();
    if (downloaded && context.mounted) {
      _showRestartToInstallSnackBar(context);
    }
  }

  /// Manual check triggered from Settings with friendly status feedback.
  static Future<void> checkManually(BuildContext context) async {
    if (!VersionService.isStoreSupported) {
      _showInfoSnackBar(
        context,
        'Las actualizaciones de la tienda solo están disponibles en Android e iOS.',
      );
      return;
    }

    _showInfoSnackBar(context, 'Verificando en $_storeName...');
    final result = await _service.check();
    if (!context.mounted) return;

    ScaffoldMessenger.maybeOf(context)?.hideCurrentSnackBar();

    if (result.isUpdateDownloaded) {
      _showRestartToInstallSnackBar(context);
      return;
    }

    if (result.storeUpdateAvailable) {
      await _showUpdateDialog(context, result);
      return;
    }

    if (result.checkFailed) {
      _showInfoSnackBar(
        context,
        'No se pudo consultar $_storeName. Revisa tu conexión o inténtalo más tarde.',
      );
      return;
    }

    _showInfoSnackBar(
      context,
      'Ya tienes la última versión instalada.',
      isSuccess: true,
    );
  }

  static Future<void> _showUpdateDialog(
    BuildContext context,
    VersionCheckResult result,
  ) async {
    if (_isPromptOpen || !context.mounted) return;
    _isPromptOpen = true;

    final bool isImmediate = VersionService.isAndroidStoreSupported &&
        result.urgency == SanctuaryUpdateUrgency.immediate &&
        result.immediateUpdateAllowed;

    final versionLabel =
        (result.latestVersion != null && result.latestVersion!.isNotEmpty)
            ? ' (v${result.latestVersion})'
            : '';

    try {
      await showDialog<void>(
        context: context,
        barrierDismissible: !isImmediate,
        builder: (dialogContext) {
          final theme = Theme.of(dialogContext);
          final tokens = dialogContext.sanctuaryTokens;

          return AlertDialog(
            backgroundColor: theme.colorScheme.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: BorderSide(color: tokens.border),
            ),
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: SanctuaryColors.sunOrange.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    LucideIcons.download,
                    size: 20,
                    color: SanctuaryColors.sunOrange,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Nueva versión disponible',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                ),
              ],
            ),
            content: Text(
              isImmediate
                  ? 'Hay una actualización importante de Biblia Inteligente$versionLabel en $_storeName. Actualiza para continuar con la mejor estabilidad.'
                  : 'Hay una nueva versión de Biblia Inteligente$versionLabel en $_storeName con mejoras y correcciones.',
              style: GoogleFonts.inter(
                fontSize: 13.5,
                height: 1.45,
                color: tokens.textSecondary,
              ),
            ),
            actions: [
              if (!isImmediate)
                TextButton(
                  onPressed: () {
                    _dismissedVersionCode = result.availableVersionCode;
                    _dismissedStoreVersion = result.latestVersion;
                    Navigator.of(dialogContext).pop();
                  },
                  child: Text(
                    'Más tarde',
                    style: GoogleFonts.inter(
                      fontWeight: FontWeight.w600,
                      color: tokens.textSecondary,
                    ),
                  ),
                ),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: SanctuaryColors.sunOrange,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: () async {
                  Navigator.of(dialogContext).pop();
                  if (!context.mounted) return;
                  await _executeUpdate(context, result, isImmediate);
                },
                child: Text(
                  'Actualizar ahora',
                  style: GoogleFonts.inter(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          );
        },
      );
    } finally {
      _isPromptOpen = false;
    }
  }

  static Future<void> _executeUpdate(
    BuildContext context,
    VersionCheckResult result,
    bool isImmediate,
  ) async {
    if (VersionService.isIosStoreSupported) {
      final opened = await _service.showIosUpdate(appStoreId: result.appStoreId);
      if (!opened && context.mounted) {
        _showInfoSnackBar(
          context,
          'No se pudo abrir la actualización en App Store.',
        );
      }
      return;
    }

    if (isImmediate) {
      final outcome = await _service.performImmediateUpdate();
      if (outcome == UpdateResultAndroid.inAppUpdateFailed && context.mounted) {
        _showInfoSnackBar(
          context,
          'No se pudo iniciar la actualización. Intenta nuevamente más tarde.',
        );
      }
      return;
    }

    if (result.flexibleUpdateAllowed) {
      _listenForAndroidDownloadCompletion(context);
      final outcome = await _service.startFlexibleUpdate();
      if (!context.mounted) return;
      if (outcome == UpdateResultAndroid.success) {
        _showRestartToInstallSnackBar(context);
      } else if (outcome == UpdateResultAndroid.inAppUpdateFailed) {
        _showInfoSnackBar(
          context,
          'No se pudo descargar la actualización. Puedes continuar leyendo offline.',
        );
      }
      return;
    }

    if (result.immediateUpdateAllowed) {
      final outcome = await _service.performImmediateUpdate();
      if (outcome == UpdateResultAndroid.inAppUpdateFailed && context.mounted) {
        _showInfoSnackBar(
          context,
          'No se pudo iniciar la actualización en Google Play.',
        );
      }
    }
  }

  static void _listenForAndroidDownloadCompletion(BuildContext context) {
    _androidInstallSub?.cancel();
    _androidInstallSub = _service.androidInstallStateStream.listen(
      (state) {
        if (state.status == InstallStatusAndroid.downloaded && context.mounted) {
          _showRestartToInstallSnackBar(context);
          _androidInstallSub?.cancel();
          _androidInstallSub = null;
        }
      },
      onError: (_) {
        _androidInstallSub?.cancel();
        _androidInstallSub = null;
      },
    );
  }

  static void _showRestartToInstallSnackBar(BuildContext context) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;

    final theme = Theme.of(context);
    final tokens = context.sanctuaryTokens;

    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          elevation: 6,
          duration: const Duration(seconds: 12),
          backgroundColor: tokens.surfaceElevated,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: tokens.border),
          ),
          content: Row(
            children: [
              Icon(
                LucideIcons.download,
                size: 18,
                color: tokens.brandOrange,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Actualización lista para instalar',
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
          action: SnackBarAction(
            label: 'Reiniciar',
            textColor: theme.colorScheme.primary,
            onPressed: () {
              unawaited(_service.completeFlexibleUpdate());
            },
          ),
        ),
      );
  }

  static void _showInfoSnackBar(
    BuildContext context,
    String message, {
    bool isSuccess = false,
  }) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;

    final theme = Theme.of(context);
    final tokens = context.sanctuaryTokens;
    final accentColor =
        isSuccess ? tokens.brandGreen : theme.colorScheme.primary;

    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          elevation: 6,
          backgroundColor: tokens.surfaceElevated,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(
              color: isSuccess
                  ? tokens.brandGreen.withValues(alpha: 0.45)
                  : tokens.border,
            ),
          ),
          content: Row(
            children: [
              Icon(
                isSuccess ? LucideIcons.checkCircle2 : LucideIcons.info,
                size: 18,
                color: accentColor,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  message,
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
  }
}
