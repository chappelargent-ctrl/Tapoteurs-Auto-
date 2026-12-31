import '../native/platform_channel.dart';

class NotificationsService {
  NotificationsService(this._platform);

  final PlatformChannel _platform;

  Future<bool> get areEnabled => _platform.areNotificationsEnabled();

  Future<void> openSettings() => _platform.openNotificationSettings();
}
