import 'package:blink/main.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const _platformChannel = MethodChannel('blink/foreground');

void main() {
  setUp(() {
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
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_platformChannel, null);
  });

  testWidgets('added slots stack, align, and can be removed', (tester) async {
    await _openWorkingHours(tester);
    await _enableDay(tester, 'Monday');

    await _tapAddSlot(tester, 'Monday');
    await _tapAddSlot(tester, 'Monday');

    expect(_slotCount(tester, '18 h : 12 m'), 3);
    expect(find.byIcon(Icons.close), findsNWidgets(2));

    final startTimes = find.text('18 h : 12 m', findRichText: true);
    expect(startTimes, findsNWidgets(3));

    final leftOffsets = <double>[];
    final topOffsets = <double>[];
    for (var index = 0; index < startTimes.evaluate().length; index++) {
      final timeField = find
          .ancestor(
            of: startTimes.at(index),
            matching: find.byType(Container),
          )
          .first;
      expect(tester.getSize(timeField), const Size(96, 36));
      leftOffsets.add(tester.getTopLeft(timeField).dx);
      topOffsets.add(tester.getTopLeft(timeField).dy);
    }

    expect(leftOffsets[1], closeTo(leftOffsets[0], 0.1));
    expect(leftOffsets[2], closeTo(leftOffsets[0], 0.1));
    expect(topOffsets[1], greaterThan(topOffsets[0]));
    expect(topOffsets[2], greaterThan(topOffsets[1]));

    await tester.tap(find.byIcon(Icons.close).first);
    await tester.pumpAndSettle();
    expect(_slotCount(tester, '18 h : 12 m'), 2);
  });

  testWidgets('copy replaces a day with only the source slots', (tester) async {
    await _openWorkingHours(tester);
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
    expect(find.byIcon(Icons.close), findsNothing);
  });
}

Future<void> _openWorkingHours(WidgetTester tester) async {
  await tester.pumpWidget(const MyApp());
  await tester.pumpAndSettle();
  await tester.tap(find.text('Working Hours'));
  await tester.pumpAndSettle();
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
