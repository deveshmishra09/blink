import 'package:blink/domain/settings.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_bridge.dart';

void main() {
  testWidgets('system Back pops only the open tab page; other tabs survive', (
    tester,
  ) async {
    await pumpWith(
      tester,
      FakeBridge(
        saved: Settings.defaults.copyWith(workingHoursEnabled: true),
      ),
    );
    await tester.tap(find.bySemanticsLabel('Schedule'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel(RegExp('^Wednesday')));
    await tester.pumpAndSettle();
    expect(find.text('Breaks on Wednesday'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Breaks on Wednesday'), findsNothing);
    expect(find.text('Break every'), findsOneWidget);
    for (final tab in ['Look', 'Settings', 'Home', 'Schedule']) {
      await tester.tap(find.bySemanticsLabel(tab));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: tab);
    }
    expect(find.text('Break every'), findsOneWidget);
  });
}
