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

/// A new start at or after the end moves the end to start + 30 min, capped
/// at 23:59 (desktop rule with fix E27).
WorkingHoursRange withStart(WorkingHoursRange range, int fromMinutes) {
  if (fromMinutes < range.toMinutes) {
    return WorkingHoursRange(
      fromMinutes: fromMinutes,
      toMinutes: range.toMinutes,
    );
  }
  final to = fromMinutes + 30 > lastMinuteOfDay
      ? lastMinuteOfDay
      : fromMinutes + 30;
  return WorkingHoursRange(
    fromMinutes: to == fromMinutes ? fromMinutes - 1 : fromMinutes,
    toMinutes: to,
  );
}

/// A new end at or before the start is ignored (E28).
WorkingHoursRange withEnd(WorkingHoursRange range, int toMinutes) =>
    toMinutes <= range.fromMinutes
    ? range
    : WorkingHoursRange(fromMinutes: range.fromMinutes, toMinutes: toMinutes);
