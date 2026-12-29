import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:in_app_update_flutter/in_app_update_flutter.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'debug_log_service.dart';

enum SanctuaryUpdateUrgency { none, flexible, immediate }

class VersionCheckResult {
  const VersionCheckResult({
    required this.installedVersion,
    this.latestVersion,
    this.minimumRequiredVersion,
    required this.urgency,
    this.storeUpdateAvailable = false,
    this.isUpdateDownloaded = false,
    this.immediateUpdateAllowed = false,
    this.flexibleUpdateAllowed = false,
    this.availableVersionCode,
    this.updatePriority = 0,
    this.appStoreId,
    this.storeUrl,
    this.platformSupported = true,
    this.checkFailed = false,
  });

  final String installedVersion;
  final String? latestVersion;
  final String? minimumRequiredVersion;
  final SanctuaryUpdateUrgency urgency;
  final bool storeUpdateAvailable;
  final bool isUpdateDownloaded;
  final bool immediateUpdateAllowed;
  final bool flexibleUpdateAllowed;
  final int? availableVersionCode;
  final int updatePriority;
  final String? appStoreId;
  final String? storeUrl;
  final bool platformSupported;
  final bool checkFailed;

  bool get isBlocked => urgency == SanctuaryUpdateUrgency.immediate;
  bool get hasActionableUpdate => storeUpdateAvailable || isUpdateDownloaded;
}

/// Coordinates cross-platform in-app updates via `in_app_update_flutter`:
/// - Android: Google Play In-App Updates API (immediate & flexible flows).
/// - iOS: iTunes Lookup check + native StoreKit sheet (`SKStoreProductViewController`).
/// - Web/Desktop/Offline: safe no-op with short timeout and silent startup errors.
class VersionService {
  VersionService({
    InAppUpdateFlutter? updatePlugin,
    http.Client? httpClient,
    this.remoteConfigUri,
    this.iosAppStoreId = defaultIosAppStoreId,
    DebugLogService? logger,
    this.storeCheckTimeout = const Duration(seconds: 6),
  })  : _updatePlugin = updatePlugin ?? InAppUpdateFlutter(),
        _httpClient = httpClient ?? http.Client(),
        _logger = logger ?? DebugLogService.instance;

  /// Optional numeric App Store ID override (e.g. via `--dart-define=IOS_APP_STORE_ID=1234567890`).
  static const String defaultIosAppStoreId =
      String.fromEnvironment('IOS_APP_STORE_ID', defaultValue: '');

  final InAppUpdateFlutter _updatePlugin;
  final http.Client _httpClient;
  final Uri? remoteConfigUri;
  final String iosAppStoreId;
  final DebugLogService _logger;
  final Duration storeCheckTimeout;

  static bool get isAndroidStoreSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static bool get isIosStoreSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  static bool get isStoreSupported =>
      isAndroidStoreSupported || isIosStoreSupported;

  /// Stream of Android flexible-update download/install state changes.
  Stream<InstallStateAndroid> get androidInstallStateStream {
    if (!isAndroidStoreSupported) {
      return const Stream<InstallStateAndroid>.empty();
    }
    return _updatePlugin.installStateStreamAndroid;
  }

  Future<VersionCheckResult> check() async {
    String installedVersion = '';
    try {
      final packageInfo = await PackageInfo.fromPlatform();
      installedVersion = packageInfo.version;
    } catch (error, stackTrace) {
      _logger.warning(
        'PackageInfo unavailable during update check',
        error: error,
        stackTrace: stackTrace,
      );
    }

    var result = VersionCheckResult(
      installedVersion: installedVersion,
      urgency: SanctuaryUpdateUrgency.none,
      platformSupported: isStoreSupported,
    );

    if (isAndroidStoreSupported) {
      result = await _checkAndroid(installedVersion);
    } else if (isIosStoreSupported) {
      result = await _checkIos(installedVersion);
    }

    if (installedVersion.isNotEmpty) {
      final remote = await _checkRemote(installedVersion);
      if (remote != null && remote.urgency.index > result.urgency.index) {
        return remote;
      }
      if (result.latestVersion == null && remote != null) {
        return remote;
      }
    }

    return result;
  }

  Future<VersionCheckResult> _checkAndroid(String installedVersion) async {
    try {
      final info =
          await _updatePlugin.checkUpdateAndroid().timeout(storeCheckTimeout);

      final isDownloaded = info.installStatus == InstallStatusAndroid.downloaded;
      final isAvailable =
          info.updateAvailability == UpdateAvailabilityAndroid.updateAvailable ||
              info.updateAvailability ==
                  UpdateAvailabilityAndroid.developerTriggeredUpdateInProgress;

      if (isDownloaded || isAvailable) {
        final preferImmediate = info.isImmediateUpdateAllowed &&
            (!info.isFlexibleUpdateAllowed ||
                info.updatePriority >= 4 ||
                info.updateAvailability ==
                    UpdateAvailabilityAndroid
                        .developerTriggeredUpdateInProgress);

        return VersionCheckResult(
          installedVersion: installedVersion,
          urgency: preferImmediate
              ? SanctuaryUpdateUrgency.immediate
              : SanctuaryUpdateUrgency.flexible,
          storeUpdateAvailable: isAvailable,
          isUpdateDownloaded: isDownloaded,
          immediateUpdateAllowed: info.isImmediateUpdateAllowed,
          flexibleUpdateAllowed: info.isFlexibleUpdateAllowed,
          availableVersionCode: info.availableVersionCode,
          updatePriority: info.updatePriority,
          platformSupported: true,
        );
      }

      return VersionCheckResult(
        installedVersion: installedVersion,
        urgency: SanctuaryUpdateUrgency.none,
        platformSupported: true,
      );
    } catch (error, stackTrace) {
      _logger.warning(
        'Google Play update check unavailable',
        error: error,
        stackTrace: stackTrace,
      );
      return VersionCheckResult(
        installedVersion: installedVersion,
        urgency: SanctuaryUpdateUrgency.none,
        platformSupported: true,
        checkFailed: true,
      );
    }
  }

  Future<VersionCheckResult> _checkIos(String installedVersion) async {
    try {
      final info =
          await _updatePlugin.checkUpdateIos().timeout(storeCheckTimeout);
      final isAvailable =
          info.updateAvailability == UpdateAvailabilityIos.updateAvailable;
      final resolvedAppStoreId = info.appStoreId.isNotEmpty
          ? info.appStoreId
          : (iosAppStoreId.isNotEmpty ? iosAppStoreId : null);

      return VersionCheckResult(
        installedVersion: info.installedVersion.isNotEmpty
            ? info.installedVersion
            : installedVersion,
        latestVersion: info.storeVersion,
        urgency: isAvailable
            ? SanctuaryUpdateUrgency.flexible
            : SanctuaryUpdateUrgency.none,
        storeUpdateAvailable: isAvailable && resolvedAppStoreId != null,
        appStoreId: resolvedAppStoreId,
        storeUrl: info.storeUrl,
        platformSupported: true,
      );
    } catch (error, stackTrace) {
      _logger.warning(
        'App Store update check unavailable',
        error: error,
        stackTrace: stackTrace,
      );
      return VersionCheckResult(
        installedVersion: installedVersion,
        urgency: SanctuaryUpdateUrgency.none,
        platformSupported: true,
        checkFailed: true,
      );
    }
  }

  /// Checks whether a previously started Android flexible update finished downloading.
  Future<bool> isFlexibleUpdateDownloaded() async {
    if (!isAndroidStoreSupported) return false;
    try {
      final info =
          await _updatePlugin.checkUpdateAndroid().timeout(storeCheckTimeout);
      return info.installStatus == InstallStatusAndroid.downloaded;
    } catch (error, stackTrace) {
      _logger.warning(
        'Checking downloaded Android update status failed',
        error: error,
        stackTrace: stackTrace,
      );
      return false;
    }
  }

  /// Triggers the Android Play Store immediate full-screen update flow.
  Future<UpdateResultAndroid> performImmediateUpdate() async {
    if (!isAndroidStoreSupported) return UpdateResultAndroid.userCanceled;
    try {
      return await _updatePlugin.startImmediateUpdateAndroid();
    } catch (error, stackTrace) {
      _logger.warning(
        'Immediate Play Store update failed',
        error: error,
        stackTrace: stackTrace,
      );
      return UpdateResultAndroid.inAppUpdateFailed;
    }
  }

  /// Starts an Android Play Store flexible background download.
  Future<UpdateResultAndroid> startFlexibleUpdate() async {
    if (!isAndroidStoreSupported) return UpdateResultAndroid.userCanceled;
    try {
      return await _updatePlugin.startFlexibleUpdateAndroid();
    } catch (error, stackTrace) {
      _logger.warning(
        'Flexible Play Store update failed',
        error: error,
        stackTrace: stackTrace,
      );
      return UpdateResultAndroid.inAppUpdateFailed;
    }
  }

  /// Completes a downloaded Android flexible update (restarts the app to apply it).
  Future<bool> completeFlexibleUpdate() async {
    if (!isAndroidStoreSupported) return false;
    try {
      await _updatePlugin.completeUpdateAndroid();
      return true;
    } catch (error, stackTrace) {
      _logger.warning(
        'Completing flexible Play Store update failed',
        error: error,
        stackTrace: stackTrace,
      );
      return false;
    }
  }

  /// Presents the native iOS App Store product page (`SKStoreProductViewController`).
  Future<bool> showIosUpdate({String? appStoreId}) async {
    if (!isIosStoreSupported) return false;
    final resolvedId = (appStoreId != null && appStoreId.isNotEmpty)
        ? appStoreId
        : iosAppStoreId;
    if (resolvedId.isEmpty) return false;

    try {
      await _updatePlugin.showUpdateForIos(appStoreId: resolvedId);
      return true;
    } catch (error, stackTrace) {
      _logger.warning(
        'Showing iOS App Store update sheet failed',
        error: error,
        stackTrace: stackTrace,
      );
      return false;
    }
  }

  Future<bool> apply(VersionCheckResult result) async {
    if (!isStoreSupported || !result.hasActionableUpdate) return false;

    if (isIosStoreSupported) {
      return showIosUpdate(appStoreId: result.appStoreId);
    }

    if (result.isUpdateDownloaded) {
      return completeFlexibleUpdate();
    }
    if (result.urgency == SanctuaryUpdateUrgency.immediate &&
        result.immediateUpdateAllowed) {
      final outcome = await performImmediateUpdate();
      return outcome == UpdateResultAndroid.success;
    }
    if (result.flexibleUpdateAllowed) {
      final outcome = await startFlexibleUpdate();
      return outcome == UpdateResultAndroid.success;
    }
    if (result.immediateUpdateAllowed) {
      final outcome = await performImmediateUpdate();
      return outcome == UpdateResultAndroid.success;
    }
    return false;
  }

  Future<VersionCheckResult?> _checkRemote(String installedVersion) async {
    final uri = remoteConfigUri;
    if (uri == null) return null;

    try {
      final response =
          await _httpClient.get(uri).timeout(const Duration(seconds: 5));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        _logger
            .warning('Remote version endpoint returned ${response.statusCode}');
        return null;
      }
      final json = jsonDecode(response.body) as Map<String, dynamic>;
      final latest = json['latest_version'] as String?;
      final minimum = json['min_required_version'] as String?;
      if (latest == null && minimum == null) return null;

      final blocked =
          minimum != null && _compare(installedVersion, minimum) < 0;
      final newer = latest != null && _compare(installedVersion, latest) < 0;
      return VersionCheckResult(
        installedVersion: installedVersion,
        latestVersion: latest,
        minimumRequiredVersion: minimum,
        urgency: blocked
            ? SanctuaryUpdateUrgency.immediate
            : newer
                ? SanctuaryUpdateUrgency.flexible
                : SanctuaryUpdateUrgency.none,
        appStoreId: iosAppStoreId.isNotEmpty ? iosAppStoreId : null,
        platformSupported: isStoreSupported,
      );
    } catch (error, stackTrace) {
      _logger.warning(
        'Remote version check failed',
        error: error,
        stackTrace: stackTrace,
      );
      return null;
    }
  }

  void dispose() => _httpClient.close();

  int _compare(String left, String right) {
    final a = _Version.parse(left);
    final b = _Version.parse(right);
    for (var index = 0; index < 3; index++) {
      if (a[index] != b[index]) return a[index].compareTo(b[index]);
    }
    return 0;
  }
}

class _Version {
  static List<int> parse(String value) {
    final core = value.split('+').first.split('-').first;
    final parts = core.split('.');
    return List<int>.generate(
      3,
      (index) => index < parts.length ? int.tryParse(parts[index]) ?? 0 : 0,
    );
  }
}
