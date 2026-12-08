import 'package:blink/presentation/about/developer_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_bridge.dart';

void main() {
  for (final (name, size) in [
    ('portrait', const Size(412, 915)),
    ('landscape', const Size(915, 412)),
  ]) {
    testWidgets('Developer lists every link and opens it ($name)', (
      tester,
    ) async {
      tester.view.physicalSize = size * 3;
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final bridge = FakeBridge();
      await pumpWith(tester, bridge, child: const DeveloperScreen());
      expect(find.text(developerName), findsWidgets);
      for (final l in developerLinks) {
        await tester.scrollUntilVisible(
          find.text(l.name),
          80,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(find.text(l.name));
        await tester.pump();
        expect(bridge.calls.last, 'openUrl ${l.url}');
      }
      expect(find.text('Source code'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  test('links run call first, socials last', () {
    expect(
      [for (final l in developerLinks) l.name],
      [
        'Book a call',
        'Portfolio',
        'GitHub',
        'Behance',
        'LinkedIn',
        'YouTube',
        'Instagram',
        'Reddit',
      ],
    );
  });
}
