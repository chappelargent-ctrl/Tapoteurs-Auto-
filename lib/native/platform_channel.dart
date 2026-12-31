import 'package:flutter/services.dart';
import '../models/tap_position.dart';

class PlatformChannel {
  static const _channel = MethodChannel('auto_tapper_2/native');

  Future<bool> isAccessibilityEnabled() async =>
      await _channel.invokeMethod<bool>('isAccessibilityEnabled') ?? false;

  Future<void> openAccessibilitySettings() =>
      _channel.invokeMethod<void>('openAccessibilitySettings');

  Future<void> openOverlaySettings() =>
      _channel.invokeMethod<void>('openOverlaySettings');

  Future<int> start({
    required List<TapPosition> points,
    required int intervalMs,
  }) async {
    final activePoints = points.where((point) => point.enabled).toList();
    if (activePoints.isEmpty) {
      throw ArgumentError('Add at least one active tap position.');
    }
    if (intervalMs < 50 || intervalMs > 2000) {
      throw ArgumentError.value(intervalMs, 'intervalMs');
    }
    return await _channel.invokeMethod<int>('start', {
          'intervalMs': intervalMs,
          'points': activePoints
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

  Future<void> resetTapCount() => _channel.invokeMethod<void>('resetTapCount');

  Future<void> clearPreferences() =>
      _channel.invokeMethod<void>('clearPreferences');
}
