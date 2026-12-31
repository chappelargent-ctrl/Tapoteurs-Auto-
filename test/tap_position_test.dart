import 'package:flutter_test/flutter_test.dart';
import 'package:auto_tapper_2/models/tap_position.dart';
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
  });
}
