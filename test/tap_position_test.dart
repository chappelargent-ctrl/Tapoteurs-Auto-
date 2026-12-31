import 'package:flutter_test/flutter_test.dart';
import 'package:auto_tapper_2/models/tap_position.dart';
import 'package:auto_tapper_2/models/tap_configuration.dart';
import 'package:auto_tapper_2/utils/app_translations.dart';

void main() {
  test('tap position round-trips coordinates and enabled state', () {
    const position = TapPosition(x: 200, y: 400, enabled: false);
    expect(TapPosition.fromJson(position.toJson()).x, 200);
    expect(TapPosition.fromJson(position.toJson()).y, 400);
    expect(TapPosition.fromJson(position.toJson()).enabled, isFalse);
  });

  test('translations keep the five provided languages and French fallback', () {
    expect(translate('fr', 'start'), 'ACTIVER');
    expect(translate('en', 'start'), 'START');
    expect(translate('es', 'start'), 'ACTIVAR');
    expect(translate('pt', 'start'), 'ATIVAR');
    expect(translate('hi', 'start'), 'शुरू करें');
    expect(translate('unknown', 'start'), 'ACTIVER');
    final keys = appTranslations.values.first.keys.toSet();
    for (final translations in appTranslations.values) {
      expect(translations.keys, containsAll(keys));
    }
  });

  test('tap configuration enforces interval and active point limits', () {
    const single = TapConfiguration(
      mode: TapMode.single,
      intervalMs: 50,
      positions: [TapPosition(x: 10, y: 20)],
    );
    expect(single.validate(), isNull);
    expect(
      const TapConfiguration(
        mode: TapMode.single,
        intervalMs: 49,
        positions: [TapPosition(x: 10, y: 20)],
      ).validate(),
      isNotNull,
    );
    const singleWithSavedMultiple = TapConfiguration(
      mode: TapMode.single,
      intervalMs: 100,
      positions: [
        TapPosition(x: 10, y: 20),
        TapPosition(x: 30, y: 40),
      ],
    );
    expect(singleWithSavedMultiple.validate(), isNull);
    expect(singleWithSavedMultiple.executionPositions, hasLength(1));
    expect(
      const TapConfiguration(
        mode: TapMode.single,
        intervalMs: 2000,
        positions: [TapPosition(x: 10, y: 20)],
        repetitions: 100001,
      ).validate(),
      isNotNull,
    );
  });
}
