import 'package:blink/domain/settings.dart';
import 'package:blink/domain/working_hours.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const s = Settings.defaults;
  DateTime monday(int h, int m, [int sec = 0]) =>
      DateTime(2026, 8, 24, h, m, sec);

  test('A24 ends are inclusive at minute resolution (E25)', () {
    expect(inWorkingHoursAt(monday(9, 0), s), isTrue);
    expect(inWorkingHoursAt(monday(18, 0, 59), s), isTrue);
    expect(inWorkingHoursAt(monday(8, 59, 59), s), isFalse);
    expect(inWorkingHoursAt(monday(18, 1), s), isFalse);
  });

  test('A27 a disabled day is out of hours all day', () {
    expect(inWorkingHoursAt(DateTime(2026, 8, 29, 12), s), isFalse); // Sat
  });

  test('A28 several ranges: the gap between them is out of hours', () {
    final split = s.withDay(
      Weekday.monday,
      const WorkingHours(
        enabled: true,
        ranges: [
          WorkingHoursRange(fromMinutes: 540, toMinutes: 720),
          WorkingHoursRange(fromMinutes: 780, toMinutes: 1020),
        ],
      ),
    );
    expect(inWorkingHoursAt(monday(12, 30), split), isFalse);
    expect(inWorkingHoursAt(monday(13, 0), split), isTrue);
  });

  test('A29 Sunday uses workingHoursSunday', () {
    final sunday = s.withDay(
      Weekday.sunday,
      const WorkingHours(enabled: true, ranges: [defaultWorkingRange]),
    );
    expect(inWorkingHoursAt(DateTime(2026, 8, 30, 10), sunday), isTrue);
    expect(inWorkingHoursAt(DateTime(2026, 8, 30, 10), s), isFalse);
  });

  test('A30 working hours disabled means always in hours', () {
    final off = s.copyWith(workingHoursEnabled: false);
    expect(inWorkingHoursAt(DateTime(2026, 8, 30, 3), off), isTrue);
  });

  group('range editing', () {
    const r = WorkingHoursRange(fromMinutes: 540, toMinutes: 1080);
    test('start before end is kept', () {
      expect(
        withStart(r, 600),
        const WorkingHoursRange(fromMinutes: 600, toMinutes: 1080),
      );
    });
    test('start at or after end pushes end by 30 min', () {
      expect(
        withStart(r, 1080),
        const WorkingHoursRange(fromMinutes: 1080, toMinutes: 1110),
      );
    });
    test('A49 E27 end is capped at 23:59', () {
      expect(
        withStart(r, 1425),
        const WorkingHoursRange(fromMinutes: 1425, toMinutes: 1439),
      );
      expect(
        withStart(r, 1439),
        const WorkingHoursRange(fromMinutes: 1438, toMinutes: 1439),
      );
    });
    test('E28 end at or before start is ignored', () {
      expect(withEnd(r, 540), r);
      expect(
        withEnd(r, 600),
        const WorkingHoursRange(fromMinutes: 540, toMinutes: 600),
      );
    });
  });

  test('nextWorkingStart skips days off and returns null when off', () {
    final friday = DateTime(2026, 8, 28, 19);
    final s = Settings.defaults.copyWith(workingHoursEnabled: true);
    // Saturday and Sunday are off by default: Monday 09:00.
    expect(nextWorkingStart(friday, s), DateTime(2026, 8, 31, 9));
    expect(
      nextWorkingStart(DateTime(2026, 8, 24, 7), s),
      DateTime(2026, 8, 24, 9),
    );
    expect(
      nextWorkingStart(friday, s.copyWith(workingHoursEnabled: false)),
      isNull,
    );
  });

  group('ranges never overlap', () {
    WorkingHoursRange r(int from, int to) =>
        WorkingHoursRange(fromMinutes: from, toMinutes: to);

    test('ends are inclusive, so touching ranges overlap', () {
      expect(rangesOverlap(r(540, 720), r(720, 800)), isTrue);
      expect(rangesOverlap(r(540, 720), r(721, 800)), isFalse);
      expect(firstOverlap([r(0, 10), r(20, 30), r(25, 40)]), (1, 2));
      expect(firstOverlap([r(0, 10), r(20, 30)]), isNull);
    });

    test('a new range goes after the last one, on a 5 minute mark', () {
      expect(freeRange([]), defaultWorkingRange);
      expect(freeRange([defaultWorkingRange]), r(1085, 1145));
      // Short of room at the end of the day: the free time is shorter.
      expect(freeRange([r(540, 1400)]), r(1405, 1439));
    });

    test('with the evening full, it takes the longest free stretch', () {
      expect(freeRange([r(600, 1439)]), r(0, 60));
      expect(freeRange([r(0, 400), r(1000, 1439)]), r(405, 465));
    });

    test('nothing when no 15 minutes are free', () {
      expect(freeRange([r(0, 1439)]), isNull);
      expect(freeRange([r(0, 700), r(710, 1439)]), isNull);
      for (final ranges in [
        [defaultWorkingRange],
        [r(0, 400), r(1000, 1439)],
        [r(600, 1439)],
      ]) {
        final added = freeRange(ranges)!;
        expect(firstOverlap([...ranges, added]), isNull);
      }
    });
  });
}
