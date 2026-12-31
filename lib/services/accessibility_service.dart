import '../native/platform_channel.dart';

class AccessibilityPermissionService {
  AccessibilityPermissionService(this._platform);

  final PlatformChannel _platform;

  Future<bool> get isEnabled => _platform.isAccessibilityEnabled();
  Future<void> openSettings() => _platform.openAccessibilitySettings();
}
