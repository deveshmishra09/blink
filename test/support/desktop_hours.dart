import 'package:blink/domain/settings.dart';

/// BreakTimer's working hours (Monday to Friday, 09:00 to 18:00, weekends
/// off) over Blink's defaults, for tests written against the desktop's
/// rules; Blink itself defaults to 09:00 to 21:00 every day.
final Settings desktopHours = () {
  var s = Settings.defaults;
  const range = WorkingHoursRange(fromMinutes: 9 * 60, toMinutes: 18 * 60);
  for (final day in Weekday.values) {
    final weekend = day == Weekday.saturday || day == Weekday.sunday;
    s = s.withDay(day, WorkingHours(enabled: !weekend, ranges: const [range]));
  }
  return s;
}();
