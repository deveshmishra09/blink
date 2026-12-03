import 'package:blink/presentation/licenses.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'the licence page lists Blink, BreakTimer, Inter and portal_labs',
    () async {
      registerLicenses();
      final entries = await LicenseRegistry.licenses.toList();
      final packages = {for (final e in entries) ...e.packages};
      expect(
        packages,
        containsAll(['Blink', 'BreakTimer', 'Inter', 'portal_labs']),
      );
      final blink = entries.firstWhere((e) => e.packages.contains('Blink'));
      final text = blink.paragraphs.map((p) => p.text).join('\n');
      expect(text, contains('Thomas James Watson'));
      expect(text, contains('GNU GENERAL PUBLIC LICENSE'));
    },
  );
}
