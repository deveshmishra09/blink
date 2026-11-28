import 'package:blink/main.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

const _platformChannel = MethodChannel('blink/foreground');

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('working-hours slots add, copy, and remove on device', (
    tester,
  ) async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_platformChannel, (call) async {
          switch (call.method) {
            case 'getStartAtLogin':
              return false;
            case 'canDrawOverlays':
            case 'isDeviceUnlocked':
              return true;
            default:
              return null;
          }
        });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(_platformChannel, null),
    );

    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Working Hours'));
    await tester.pumpAndSettle();
    await _enableDay(tester, 'Monday');
    await _enableDay(tester, 'Tuesday');

    await _tapAddSlot(tester, 'Tuesday');
    expect(_slotCount(tester, '09 h : 00 m'), 2);

    await tester.tap(_iconClosestToDay(tester, 'Monday', Icons.copy_outlined));
    await tester.pumpAndSettle();
    final dialog = find.byType(Dialog);
    await tester.tap(
      find.descendant(of: dialog, matching: find.text('Tuesday')),
    );
    await tester.tap(find.descendant(of: dialog, matching: find.text('Apply')));
    await tester.pumpAndSettle();
    expect(_slotCount(tester, '18 h : 12 m'), 2);
    expect(_slotCount(tester, '09 h : 00 m'), 0);

    await _tapAddSlot(tester, 'Monday');
    await _tapAddSlot(tester, 'Monday');
    expect(_slotCount(tester, '18 h : 12 m'), 4);

    final startTimes = find.text('18 h : 12 m', findRichText: true);
    final firstField = find
        .ancestor(of: startTimes.first, matching: find.byType(Container))
        .first;
    final secondSlotField = find
        .ancestor(of: startTimes.at(2), matching: find.byType(Container))
        .first;
    expect(tester.getSize(firstField), const Size(96, 36));
    expect(tester.getSize(secondSlotField), const Size(96, 36));
    expect(
      tester.getTopLeft(firstField).dx,
      closeTo(tester.getTopLeft(secondSlotField).dx, 0.1),
    );

    await tester.tap(find.byIcon(Icons.close).first);
    await tester.pumpAndSettle();
    expect(_slotCount(tester, '18 h : 12 m'), 3);
  });
}

Future<void> _enableDay(WidgetTester tester, String day) async {
  await tester.tap(_closestToDay(tester, day, find.byType(Switch)));
  await tester.pumpAndSettle();
}

Future<void> _tapAddSlot(WidgetTester tester, String day) async {
  await tester.tap(_iconClosestToDay(tester, day, Icons.add));
  await tester.pumpAndSettle();
}

Finder _iconClosestToDay(WidgetTester tester, String day, IconData icon) =>
    _closestToDay(tester, day, find.byIcon(icon));

Finder _closestToDay(WidgetTester tester, String day, Finder candidates) {
  final dayCenter = tester.getCenter(find.text(day));
  var nearestIndex = 0;
  var nearestDistance = double.infinity;
  for (var index = 0; index < candidates.evaluate().length; index++) {
    final candidateCenter = tester.getCenter(candidates.at(index));
    final distance = (candidateCenter.dy - dayCenter.dy).abs();
    if (distance < nearestDistance) {
      nearestDistance = distance;
      nearestIndex = index;
    }
  }
  return candidates.at(nearestIndex);
}

int _slotCount(WidgetTester tester, String startTime) =>
    find.text(startTime, findRichText: true).evaluate().length;
