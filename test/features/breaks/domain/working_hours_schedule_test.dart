import 'package:blink/features/breaks/domain/working_hours_schedule.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const weekdaySchedule = {
    'startH': '09',
    'startM': '00',
    'endH': '17',
    'endM': '00',
  };
  const overnightSchedule = {
    'startH': '22',
    'startM': '00',
    'endH': '06',
    'endM': '00',
  };

  test('disabled working hours allow breaks regardless of day selection', () {
    expect(
      WorkingHoursSchedule.isWithin(
        now: DateTime(2026, 11, 27, 2),
        enabled: false,
        dayEnabled: false,
        schedule: weekdaySchedule,
      ),
      isTrue,
    );
  });

  test('enabled schedules include start and exclude end', () {
    expect(
      WorkingHoursSchedule.isWithin(
        now: DateTime(2026, 11, 27, 9),
        enabled: true,
        dayEnabled: true,
        schedule: weekdaySchedule,
      ),
      isTrue,
    );
    expect(
      WorkingHoursSchedule.isWithin(
        now: DateTime(2026, 11, 27, 17),
        enabled: true,
        dayEnabled: true,
        schedule: weekdaySchedule,
      ),
      isFalse,
    );
  });

  test('multiple schedules allow breaks during any configured range', () {
    const schedules = [
      {'startH': '09', 'startM': '00', 'endH': '12', 'endM': '00'},
      {'startH': '13', 'startM': '00', 'endH': '17', 'endM': '00'},
    ];

    expect(
      WorkingHoursSchedule.isWithinAny(
        now: DateTime(2026, 11, 27, 14),
        enabled: true,
        dayEnabled: true,
        schedules: schedules,
      ),
      isTrue,
    );
    expect(
      WorkingHoursSchedule.isWithinAny(
        now: DateTime(2026, 11, 27, 12, 30),
        enabled: true,
        dayEnabled: true,
        schedules: schedules,
      ),
      isFalse,
    );
  });

  test('an enabled day with no schedule is outside working hours', () {
    expect(
      WorkingHoursSchedule.isWithinAny(
        now: DateTime(2026, 11, 27, 14),
        enabled: true,
        dayEnabled: true,
        schedules: const <Map<String, String>>[],
      ),
      isFalse,
    );
  });

  test('overnight schedules span midnight', () {
    expect(
      WorkingHoursSchedule.isWithin(
        now: DateTime(2026, 11, 27, 23),
        enabled: true,
        dayEnabled: true,
        schedule: overnightSchedule,
      ),
      isTrue,
    );
    expect(
      WorkingHoursSchedule.isWithin(
        now: DateTime(2026, 11, 28, 5),
        enabled: true,
        dayEnabled: true,
        schedule: overnightSchedule,
      ),
      isTrue,
    );
    expect(
      WorkingHoursSchedule.isWithin(
        now: DateTime(2026, 11, 28, 6),
        enabled: true,
        dayEnabled: true,
        schedule: overnightSchedule,
      ),
      isFalse,
    );
  });
}
