import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:auto_tapper_2/models/tap_configuration.dart';
import 'package:auto_tapper_2/models/tap_position.dart';
import 'package:auto_tapper_2/native/platform_channel.dart';

void main() {
  const channel = MethodChannel('auto_tapper_2/native');
  final calls = <MethodCall>[];

  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    calls.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      if (call.method == 'isOverlayPermissionGranted' ||
          call.method == 'isOverlayRunning') {
        return true;
      }
      return null;
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test('overlay channel reports explicit Android permission and service state',
      () async {
    final platform = PlatformChannel();

    expect(await platform.isOverlayPermissionGranted(), isTrue);
    expect(await platform.isOverlayRunning(), isTrue);
    expect(calls.map((call) => call.method),
        ['isOverlayPermissionGranted', 'isOverlayRunning']);
  });

  test('overlay start sends mode, coordinates, enabled flags, and limits',
      () async {
    final platform = PlatformChannel();
    await platform.startOverlay(
      configuration: const TapConfiguration(
        mode: TapMode.multiple,
        intervalMs: 250,
        repetitions: 3,
        durationSeconds: 30,
        pauseBetweenSequencesMs: 150,
        positions: [
          TapPosition(x: 10, y: 20),
          TapPosition(x: 30, y: 40, enabled: false),
        ],
      ),
      positions: const [
        TapPosition(x: 10, y: 20),
        TapPosition(x: 30, y: 40, enabled: false),
      ],
      opacity: .7,
      labels: const {'startLabel': 'Start'},
    );

    expect(calls, hasLength(1));
    expect(calls.single.method, 'startOverlay');
    final arguments = calls.single.arguments as Map<Object?, Object?>;
    expect(arguments['mode'], 'multiple');
    expect(arguments['intervalMs'], 250);
    expect(arguments['repetitions'], 3);
    expect(arguments['durationSeconds'], 30);
    expect(arguments['pauseBetweenSequencesMs'], 150);
    expect(arguments['opacity'], .7);
    expect(arguments['startLabel'], 'Start');
    expect(arguments['positions'], [
      {'x': 10, 'y': 20, 'enabled': true},
      {'x': 30, 'y': 40, 'enabled': false},
    ]);
  });

  test('invalid overlay configuration is not sent to Android', () async {
    final platform = PlatformChannel();
    expect(
      () => platform.startOverlay(
        configuration: const TapConfiguration(
          mode: TapMode.single,
          intervalMs: 49,
          positions: [TapPosition(x: 10, y: 20)],
        ),
        positions: const [TapPosition(x: 10, y: 20)],
        opacity: .85,
        labels: const {},
      ),
      throwsArgumentError,
    );
    expect(calls, isEmpty);
  });
}
