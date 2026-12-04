import 'package:blink/presentation/settings/battery_notes.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('extreme saver note names each vendor mode', () {
    expect(extremeSaverNote('Google'), contains('Essential apps'));
    expect(extremeSaverNote('samsung'), contains('Maximum power saving'));
    expect(extremeSaverNote('Redmi'), contains('Ultra battery saver'));
    expect(extremeSaverNote(''), contains('extreme or ultra battery saver'));
  });

  test('manufacturer notes cover the known battery managers', () {
    expect(manufacturerNote('Xiaomi'), contains('Autostart'));
    expect(manufacturerNote('Google'), isNull);
  });
}
