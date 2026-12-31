import 'package:flutter/services.dart';
import '../models/tap_configuration.dart';

class PlatformChannel {
  static const _channel = MethodChannel('auto_tapper_2/native');

  Future<bool> isAccessibilityEnabled() async =>
      await _channel.invokeMethod<bool>('isAccessibilityEnabled') ?? false;

  Future<void> openAccessibilitySettings() =>
      _channel.invokeMethod<void>('openAccessibilitySettings');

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

  Future<Map<String, int>> getStatistics() async {
    final values =
        await _channel.invokeMapMethod<String, int>('getStatistics');
    return values ?? const <String, int>{};
  }

  Future<void> resetTapCount() => _channel.invokeMethod<void>('resetTapCount');

  Future<void> clearPreferences() =>
      _channel.invokeMethod<void>('clearPreferences');
}
