import 'dart:convert';
import 'package:flutter/services.dart';
import '../models/tap_position.dart';

class StorageService {
  StorageService._(this._values);

  static const _channel = MethodChannel('auto_tapper_2/native');
  final Map<String, Object?> _values;

  static Future<StorageService> create() async {
    final values =
        await _channel.invokeMapMethod<String, Object?>('loadPreferences') ??
            <String, Object?>{};
    return StorageService._(values);
  }

  int get intervalMs => _values['intervalMs'] as int? ?? 500;
  double get opacity => ((_values['opacityMilli'] as int?) ?? 850) / 1000;
  String get language => _values['language'] as String? ?? 'fr';
  bool get darkMode => _values['darkMode'] as bool? ?? false;
  String get mode => _values['mode'] as String? ?? 'single';
  String? get profile => _values['profile'] as String?;
  int get tapCount => _values['tapCount'] as int? ?? 0;
  int get repetitions => _values['repetitions'] as int? ?? 0;
  int get durationSeconds => _values['durationSeconds'] as int? ?? 0;
  int get pauseBetweenSequencesMs =>
      _values['pauseBetweenSequencesMs'] as int? ?? 0;

  List<TapPosition> get positions {
    final encoded = _values['positions'] as String?;
    if (encoded == null) return const [TapPosition(x: 200, y: 400)];
    final decoded = jsonDecode(encoded) as List<dynamic>;
    return decoded
        .map((value) => TapPosition.fromJson(value as Map<String, dynamic>))
        .toList();
  }

  Future<void> save({
    required int intervalMs,
    required double opacity,
    required String language,
    required bool darkMode,
    required String mode,
    required String profile,
    required int repetitions,
    required int durationSeconds,
    required int pauseBetweenSequencesMs,
    required int tapCount,
    required List<TapPosition> positions,
  }) async {
    final data = <String, Object>{
      'intervalMs': intervalMs,
      'opacityMilli': (opacity * 1000).round(),
      'language': language,
      'darkMode': darkMode,
      'mode': mode,
      'profile': profile,
      'repetitions': repetitions,
      'durationSeconds': durationSeconds,
      'pauseBetweenSequencesMs': pauseBetweenSequencesMs,
      'tapCount': tapCount,
      'positions':
          jsonEncode(positions.map((point) => point.toJson()).toList()),
    };
    await _channel.invokeMethod<void>('savePreferences', data);
    _values.addAll(data);
  }

  Future<void> clear() async {
    await _channel.invokeMethod<void>('clearPreferences');
    _values.clear();
  }
}
