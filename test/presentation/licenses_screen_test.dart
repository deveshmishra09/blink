import 'package:blink/presentation/about/licenses_screen.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_bridge.dart';

void main() {
  testWidgets('Licences list packages and open one in the app style', (
    tester,
  ) async {
    Future<List<(String, List<LicenseEntry>)>> load() async => [
      (
        'Blink',
        [
          const LicenseEntryWithLineBreaks(['Blink'], 'GPL text here'),
        ],
      ),
      (
        'riverpod',
        [
          const LicenseEntryWithLineBreaks(['riverpod'], 'MIT one'),
          const LicenseEntryWithLineBreaks(['riverpod'], 'MIT two'),
        ],
      ),
    ];
    await pumpWith(tester, FakeBridge(), child: LicensesScreen(load: load));
    await tester.pumpAndSettle();
    expect(find.text('Licences'), findsOneWidget);
    expect(find.text('1 licence'), findsOneWidget);
    expect(find.text('2 licences'), findsOneWidget);
    await tester.tap(find.text('riverpod'));
    await tester.pumpAndSettle();
    expect(find.text('MIT one'), findsOneWidget);
    expect(find.text('MIT two'), findsOneWidget);
    expect(find.bySemanticsLabel('Back'), findsOneWidget);
  });

  test('Blink sorts first, then A to Z', () async {
    LicenseRegistry.reset();
    LicenseRegistry.addLicense(
      () => Stream.fromIterable(const [
        LicenseEntryWithLineBreaks(['zeta'], 'z'),
        LicenseEntryWithLineBreaks(['Alpha'], 'a'),
        LicenseEntryWithLineBreaks(['Blink'], 'b'),
      ]),
    );
    final names = [for (final (n, _) in await collectLicenses()) n];
    expect(names, ['Blink', 'Alpha', 'zeta']);
  });
}
