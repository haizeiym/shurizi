import 'package:flutter/foundation.dart';
import 'package:in_app_update/in_app_update.dart';
import 'package:url_launcher/url_launcher.dart';

/// 与 android/app/build.gradle.kts 中的 applicationId 保持一致
const googlePlayPackageId = 'com.shurizi.app';

Uri get googlePlayMarketUri => Uri.parse('market://details?id=$googlePlayPackageId');
Uri get googlePlayWebUri => Uri.parse('https://play.google.com/store/apps/details?id=$googlePlayPackageId');

class UpdateCheckResult {
  const UpdateCheckResult({
    required this.hasUpdate,
    required this.message,
    this.canInAppUpdate = false,
  });

  final bool hasUpdate;
  final String message;
  final bool canInAppUpdate;
}

bool get _isAndroidNative => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
bool get isGooglePlayUpdateSupported => _isAndroidNative;

Future<bool> openGooglePlayStore() async {
  try {
    if (_isAndroidNative && await canLaunchUrl(googlePlayMarketUri)) {
      final launched = await launchUrl(googlePlayMarketUri, mode: LaunchMode.externalApplication);
      if (launched) return true;
    }
    return await launchUrl(googlePlayWebUri, mode: LaunchMode.externalApplication);
  } catch (err, stack) {
    debugPrint('跳转 Google Play 失败: $err\n$stack');
    return false;
  }
}

Future<UpdateCheckResult> checkForStoreUpdate({
  required String currentVersion,
  required int currentBuild,
}) async {
  if (!_isAndroidNative) {
    return UpdateCheckResult(
      hasUpdate: false,
      message: '当前版本 v$currentVersion ($currentBuild)，可点击下方前往 Google Play 查看商店页。',
    );
  }
  try {
    final info = await InAppUpdate.checkForUpdate();
    if (info.updateAvailability == UpdateAvailability.updateAvailable) {
      return UpdateCheckResult(
        hasUpdate: true,
        canInAppUpdate: info.immediateUpdateAllowed || info.flexibleUpdateAllowed,
        message: '发现新版本（构建号 ${info.availableVersionCode ?? '最新'}），可立即更新或前往 Google Play。',
      );
    }
    return UpdateCheckResult(
      hasUpdate: false,
      message: '当前已是 Google Play 最新版本（v$currentVersion+$currentBuild）。',
    );
  } catch (err) {
    debugPrint('Google Play 检查更新回退: $err');
    return UpdateCheckResult(
      hasUpdate: false,
      message: '当前非 Google Play 商店安装或网络受限，可点击前往 Google Play 手动检查更新。',
    );
  }
}

Future<bool> startStoreUpdate({required bool preferInApp}) async {
  if (_isAndroidNative && preferInApp) {
    try {
      final result = await InAppUpdate.performImmediateUpdate();
      if (result == AppUpdateResult.success) return true;
    } catch (err) {
      debugPrint('Play 应用内更新失败，回退至商店页: $err');
    }
  }
  return openGooglePlayStore();
}
