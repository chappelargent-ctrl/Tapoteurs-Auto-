import '../models/tap_configuration.dart';
import '../models/tap_position.dart';
import '../native/platform_channel.dart';

class OverlayService {
  OverlayService(this._platform);

  final PlatformChannel _platform;

  Future<bool> get hasPermission => _platform.isOverlayPermissionGranted();
  Future<bool> get isRunning => _platform.isOverlayRunning();

  Future<void> openPermissionSettings() => _platform.openOverlaySettings();

  Future<void> show({
    required TapConfiguration configuration,
    required List<TapPosition> positions,
    required double opacity,
    required Map<String, String> labels,
  }) =>
      _platform.startOverlay(
        configuration: configuration,
        positions: positions,
        opacity: opacity,
        labels: labels,
      );

  Future<void> update({
    required TapConfiguration configuration,
    required List<TapPosition> positions,
    required double opacity,
    required Map<String, String> labels,
  }) =>
      show(
        configuration: configuration,
        positions: positions,
        opacity: opacity,
        labels: labels,
      );

  Future<void> hide() => _platform.stopOverlay();

  void setEventHandlers({
    required void Function(int index, int x, int y) onPointChanged,
    required void Function() onStopped,
    required void Function(bool running, bool paused) onTapStateChanged,
  }) =>
      _platform.setOverlayEventHandlers(
        onPointChanged: onPointChanged,
        onStopped: onStopped,
        onTapStateChanged: onTapStateChanged,
      );
}
