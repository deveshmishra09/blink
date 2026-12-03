import 'settings.dart';

/// Port of BreakTimer `checkInWorkingHoursAt` (Study 4.2, PRD FR-ENG-8).
///
/// Both range ends are inclusive at minute resolution, so a 09:00 to 18:00
/// range includes 18:00:00 to 18:00:59 (E25). Ranges never cross midnight.
bool inWorkingHoursAt(DateTime now, Settings settings) {
  if (!settings.workingHoursEnabled) return true;
  final today = settings.hoursFor(Weekday.of(now));
  if (!today.enabled) return false;
  final minute = now.hour * 60 + now.minute;
  return today.ranges.any(
    (r) => minute >= r.fromMinutes && minute <= r.toMinutes,
  );
}
