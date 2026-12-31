import 'package:flutter/services.dart';
import '../models/tap_configuration.dart';
import '../models/tap_position.dart';

class PlatformChannel {
  static const _channel = MethodChannel('auto_tapper_2/native');

  Future<bool> isAccessibilityEnabled() async =>
      await _channel.invokeMethod<bool>('isAccessibilityEnabled') ?? false;

  Future<void> openAccessibilitySettings() =>
      _channel.invokeMethod<void>('openAccessibilitySettings');

  Future<bool> isOverlayPermissionGranted() async =>
      await _channel.invokeMethod<bool>('isOverlayPermissionGranted') ?? false;

  Future<void> openOverlaySettings() =>
      _channel.invokeMethod<void>('openOverlaySettings');

  Future<bool> areNotificationsEnabled() async =>
      await _channel.invokeMethod<bool>('areNotificationsEnabled') ?? false;

  Future<void> openNotificationSettings() =>
      _channel.invokeMethod<void>('openNotificationSettings');

  Future<bool> isOverlayRunning() async =>
      await _channel.invokeMethod<bool>('isOverlayRunning') ?? false;

  Future<void> startOverlay({
    required TapConfiguration configuration,
    required List<TapPosition> positions,
    required double opacity,
    required Map<String, String> labels,
  }) {
    final error = configuration.validate();
    if (error != null) throw ArgumentError(error);
    return _channel.invokeMethod<void>('startOverlay', {
        'mode': configuration.mode.name,
        'intervalMs': configuration.intervalMs,
        'repetitions': configuration.repetitions,
        'durationSeconds': configuration.durationSeconds,
        'pauseBetweenSequencesMs': configuration.pauseBetweenSequencesMs,
        'positions': positions.map((point) => point.toJson()).toList(),
        'opacity': opacity,
        ...labels,
      });
  }

  Future<void> stopOverlay() =>
      _channel.invokeMethod<void>('stopOverlay');

  void setOverlayEventHandlers({
    required void Function(int index, int x, int y) onPointChanged,
    required void Function() onStopped,
    required void Function(bool running, bool paused) onTapStateChanged,
  }) {
    _channel.setMethodCallHandler((call) async {
      switch (call.method) {
        case 'overlayPointChanged':
          final values = call.arguments as Map<Object?, Object?>;
          onPointChanged(
            (values['index'] as num).toInt(),
            (values['x'] as num).toInt(),
            (values['y'] as num).toInt(),
          );
          return null;
        case 'overlayStopped':
          onStopped();
          return null;
        case 'tapStateChanged':
          final values = call.arguments as Map<Object?, Object?>;
          onTapStateChanged(
            values['running'] as bool,
            values['paused'] as bool,
          );
          return null;
        default:
          throw MissingPluginException('Unknown native callback: ${call.method}');
      }
    });
  }

  Future<int> start({
    required TapConfiguration configuration,
  }) async {
    final error = configuration.validate();
    if (error != null) {
      throw ArgumentError(error);
    }
    return await _channel.invokeMethod<int>('start', {
          'intervalMs': configuration.intervalMs,
          'repetitions': configuration.repetitions,
          'durationSeconds': configuration.durationSeconds,
          'pauseBetweenSequencesMs': configuration.pauseBetweenSequencesMs,
          'points': configuration.executionPositions
              .map((point) => {'x': point.x, 'y': point.y})
              .toList(),
        }) ??
        0;
  }

  Future<void> stop() => _channel.invokeMethod<void>('stop');

  Future<void> setPaused(bool paused) =>
      _channel.invokeMethod<void>('setPaused', {'paused': paused});

  Future<bool> isRunning() async =>
      await _channel.invokeMethod<bool>('isRunning') ?? false;

  Future<bool> isPaused() async =>
      await _channel.invokeMethod<bool>('isPaused') ?? false;

  Future<Map<String, int>> getStatistics() async {
    final values =
        await _channel.invokeMapMethod<String, int>('getStatistics');
    return values ?? const <String, int>{};
  }

  Future<void> resetTapCount() => _channel.invokeMethod<void>('resetTapCount');

  Future<void> clearPreferences() =>
      _channel.invokeMethod<void>('clearPreferences');
}
