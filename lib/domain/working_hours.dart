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

/// The next moment working hours begin after [now], within a week; null
/// when working hours are off or no day has a range. Used by Home to say
/// when breaks come back.
DateTime? nextWorkingStart(DateTime now, Settings settings) {
  if (!settings.workingHoursEnabled) return null;
  final midnight = DateTime(now.year, now.month, now.day);
  for (var d = 0; d <= 7; d++) {
    final day = DateTime(midnight.year, midnight.month, midnight.day + d);
    final hours = settings.hoursFor(Weekday.of(day));
    if (!hours.enabled) continue;
    final starts = [for (final r in hours.ranges) r.fromMinutes]..sort();
    for (final m in starts) {
      final at = day.add(Duration(minutes: m));
      if (at.isAfter(now)) return at;
    }
  }
  return null;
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

/// Whether two ranges share a minute (both ends are inclusive).
bool rangesOverlap(WorkingHoursRange a, WorkingHoursRange b) =>
    a.fromMinutes <= b.toMinutes && b.fromMinutes <= a.toMinutes;

/// The first two ranges of [ranges] that overlap, by index; null when
/// none do. A day may never be saved with an overlap.
(int, int)? firstOverlap(List<WorkingHoursRange> ranges) {
  for (var i = 0; i < ranges.length; i++) {
    for (var j = i + 1; j < ranges.length; j++) {
      if (rangesOverlap(ranges[i], ranges[j])) return (i, j);
    }
  }
  return null;
}

/// A new range that overlaps none of [ranges]: up to [length] minutes in
/// the free time after the last range, else in the longest free stretch,
/// starting on a 5 minute mark. Null when no stretch of [minimum] minutes
/// is left in the day.
WorkingHoursRange? freeRange(
  List<WorkingHoursRange> ranges, {
  int length = 60,
  int minimum = 15,
}) {
  if (ranges.isEmpty) return defaultWorkingRange;
  final sorted = [...ranges]
    ..sort((a, b) => a.fromMinutes.compareTo(b.fromMinutes));
  // Free stretches as inclusive (first, last) minutes.
  final gaps = <(int, int)>[];
  var next = 0;
  for (final r in sorted) {
    if (r.fromMinutes > next) gaps.add((next, r.fromMinutes - 1));
    if (r.toMinutes + 1 > next) next = r.toMinutes + 1;
  }
  if (next <= lastMinuteOfDay) gaps.add((next, lastMinuteOfDay));
  WorkingHoursRange? fit((int, int) gap) {
    final from = (gap.$1 + 4) ~/ 5 * 5;
    final to = from + length > gap.$2 ? gap.$2 : from + length;
    return to - from >= minimum
        ? WorkingHoursRange(fromMinutes: from, toMinutes: to)
        : null;
  }

  final latest = sorted.map((r) => r.toMinutes).reduce((a, b) => a > b ? a : b);
  final after = gaps.where((g) => g.$1 > latest);
  if (after.isNotEmpty) {
    final r = fit(after.first);
    if (r != null) return r;
  }
  final longest = [...gaps]
    ..sort((a, b) => (b.$2 - b.$1).compareTo(a.$2 - a.$1));
  for (final g in longest) {
    final r = fit(g);
    if (r != null) return r;
  }
  return null;
}
