import 'package:flutter/foundation.dart';
import 'package:in_app_update_flutter/in_app_update_flutter.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// Resultado del chequeo de actualización de la aplicación (Android e iOS)
class AppVersionStatus {
  final String appName;
  final String packageName;
  final String version;
  final String buildNumber;
  final bool isUpdateAvailable;
  final bool isUpdateDownloaded;
  final bool immediateAllowed;
  final bool flexibleAllowed;
  final int? availableVersionCode;
  final String? storeVersion;
  final String? appStoreId;
  final String? errorMessage;

  const AppVersionStatus({
    required this.appName,
    required this.packageName,
    required this.version,
    required this.buildNumber,
    this.isUpdateAvailable = false,
    this.isUpdateDownloaded = false,
    this.immediateAllowed = false,
    this.flexibleAllowed = false,
    this.availableVersionCode,
    this.storeVersion,
    this.appStoreId,
    this.errorMessage,
  });

  String get formattedVersion => 'v$version+$buildNumber';
}

/// Servicio integral para gestión de versiones y actualizaciones nativas
/// con `in_app_update_flutter` (Google Play en Android y App Store en iOS).
class VersionService {
  VersionService._();

  static final VersionService instance = VersionService._();
  final InAppUpdateFlutter _plugin = InAppUpdateFlutter();

  static bool get _isAndroidSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static bool get _isIosSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  PackageInfo? _cachedPackageInfo;

  /// Obtiene los metadatos de versión local del paquete
  Future<PackageInfo> getPackageInfo() async {
    if (_cachedPackageInfo != null) return _cachedPackageInfo!;
    _cachedPackageInfo = await PackageInfo.fromPlatform();
    return _cachedPackageInfo!;
  }

  /// Verifica si hay actualizaciones disponibles en Google Play (Android) o App Store (iOS)
  Future<AppVersionStatus> checkForUpdate() async {
    try {
      final info = await getPackageInfo();

      if (_isAndroidSupported) {
        try {
          final updateInfo = await _plugin
              .checkUpdateAndroid()
              .timeout(const Duration(seconds: 6));

          final isDownloaded =
              updateInfo.installStatus == InstallStatusAndroid.downloaded;
          final isAvailable = updateInfo.updateAvailability ==
                  UpdateAvailabilityAndroid.updateAvailable ||
              updateInfo.updateAvailability ==
                  UpdateAvailabilityAndroid.developerTriggeredUpdateInProgress;

          return AppVersionStatus(
            appName: info.appName,
            packageName: info.packageName,
            version: info.version,
            buildNumber: info.buildNumber,
            isUpdateAvailable: isAvailable,
            isUpdateDownloaded: isDownloaded,
            immediateAllowed: updateInfo.isImmediateUpdateAllowed,
            flexibleAllowed: updateInfo.isFlexibleUpdateAllowed,
            availableVersionCode: updateInfo.availableVersionCode,
          );
        } catch (e) {
          debugPrint(
              '[VersionService] Error al verificar actualización en Play Store: $e');
          return AppVersionStatus(
            appName: info.appName,
            packageName: info.packageName,
            version: info.version,
            buildNumber: info.buildNumber,
            errorMessage: e.toString(),
          );
        }
      }

      if (_isIosSupported) {
        try {
          final iosInfo = await _plugin
              .checkUpdateIos()
              .timeout(const Duration(seconds: 6));
          final isAvailable = iosInfo.updateAvailability ==
              UpdateAvailabilityIos.updateAvailable;

          return AppVersionStatus(
            appName: info.appName,
            packageName: info.packageName,
            version: info.version,
            buildNumber: info.buildNumber,
            isUpdateAvailable: isAvailable,
            storeVersion: iosInfo.storeVersion,
            appStoreId: iosInfo.appStoreId,
          );
        } catch (e) {
          debugPrint(
              '[VersionService] Error al verificar actualización en App Store: $e');
          return AppVersionStatus(
            appName: info.appName,
            packageName: info.packageName,
            version: info.version,
            buildNumber: info.buildNumber,
            errorMessage: e.toString(),
          );
        }
      }

      return AppVersionStatus(
        appName: info.appName,
        packageName: info.packageName,
        version: info.version,
        buildNumber: info.buildNumber,
      );
    } catch (e) {
      debugPrint('[VersionService] Error inesperado en PackageInfo: $e');
      return const AppVersionStatus(
        appName: 'Biblia Inteligente',
        packageName: 'com.elshaddai.biblia_inteligente',
        version: '1.0.2',
        buildNumber: '4',
      );
    }
  }

  /// Ejecuta una actualización inmediata en Android
  Future<UpdateResultAndroid> performImmediateUpdate() async {
    if (!_isAndroidSupported) return UpdateResultAndroid.userCanceled;
    try {
      return await _plugin.startImmediateUpdateAndroid();
    } catch (e) {
      debugPrint('[VersionService] Error en startImmediateUpdateAndroid: $e');
      return UpdateResultAndroid.inAppUpdateFailed;
    }
  }

  /// Inicia una actualización flexible en segundo plano en Android
  Future<UpdateResultAndroid> startFlexibleUpdate() async {
    if (!_isAndroidSupported) return UpdateResultAndroid.userCanceled;
    try {
      return await _plugin.startFlexibleUpdateAndroid();
    } catch (e) {
      debugPrint('[VersionService] Error en startFlexibleUpdateAndroid: $e');
      return UpdateResultAndroid.inAppUpdateFailed;
    }
  }

  /// Completa la actualización flexible descargada en Android
  Future<void> completeFlexibleUpdate() async {
    if (!_isAndroidSupported) return;
    try {
      await _plugin.completeUpdateAndroid();
    } catch (e) {
      debugPrint('[VersionService] Error en completeUpdateAndroid: $e');
    }
  }

  /// Muestra la hoja nativa de actualización de App Store en iOS
  Future<void> showIosUpdate({required String appStoreId}) async {
    if (!_isIosSupported || appStoreId.isEmpty) return;
    try {
      await _plugin.showUpdateForIos(appStoreId: appStoreId);
    } catch (e) {
      debugPrint('[VersionService] Error en showUpdateForIos: $e');
    }
  }
}
