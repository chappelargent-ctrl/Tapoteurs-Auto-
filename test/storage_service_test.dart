import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:auto_tapper_2/models/tap_position.dart';
import 'package:auto_tapper_2/services/storage_service.dart';

void main() {
  const channel = MethodChannel('auto_tapper_2/native');
  final preferences = <String, Object>{};

  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    preferences.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      switch (call.method) {
        case 'loadPreferences':
          return Map<String, Object>.from(preferences);
        case 'savePreferences':
          preferences.addAll(
            Map<String, Object>.from(call.arguments as Map),
          );
          return null;
        case 'clearPreferences':
          preferences.clear();
          return null;
        default:
          throw PlatformException(code: 'UNEXPECTED_METHOD');
      }
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test('settings and coordinate lists persist through native preferences', () async {
    final storage = await StorageService.create();
    await storage.save(
      intervalMs: 750,
      opacity: .7,
      language: 'fr',
      darkMode: true,
      mode: 'multiple',
      profile: 'fast',
      repetitions: 4,
      durationSeconds: 30,
      pauseBetweenSequencesMs: 200,
      tapCount: 123,
      positions: const [
        TapPosition(x: 12, y: 34),
        TapPosition(x: 56, y: 78, enabled: false),
      ],
    );

    final restored = await StorageService.create();
    expect(restored.intervalMs, 750);
    expect(restored.opacity, .7);
    expect(restored.language, 'fr');
    expect(restored.darkMode, isTrue);
    expect(restored.mode, 'multiple');
    expect(restored.profile, 'fast');
    expect(restored.repetitions, 4);
    expect(restored.durationSeconds, 30);
    expect(restored.pauseBetweenSequencesMs, 200);
    expect(restored.tapCount, 123);
    expect(restored.positions, hasLength(2));
    expect(restored.positions.last.enabled, isFalse);
  });

  test('clear removes saved preferences', () async {
    final storage = await StorageService.create();
    await storage.save(
      intervalMs: 500,
      opacity: .85,
      language: 'en',
      darkMode: false,
      mode: 'single',
      profile: 'normal',
      repetitions: 0,
      durationSeconds: 0,
      pauseBetweenSequencesMs: 0,
      tapCount: 0,
      positions: const [TapPosition(x: 1, y: 2)],
    );
    await storage.clear();
    expect(preferences, isEmpty);
  });
}
