class WorkingHoursSchedule {
  static bool isWithinAny({
    required DateTime now,
    required bool enabled,
    required bool dayEnabled,
    required List<Map<String, String>> schedules,
  }) {
    if (!enabled) {
      return true;
    }
    if (!dayEnabled) {
      return false;
    }

    return schedules.any(
      (schedule) => isWithin(
        now: now,
        enabled: true,
        dayEnabled: true,
        schedule: schedule,
      ),
    );
  }

  static bool isWithin({
    required DateTime now,
    required bool enabled,
    required bool dayEnabled,
    required Map<String, String> schedule,
  }) {
    if (!enabled) {
      return true;
    }
    if (!dayEnabled) {
      return false;
    }

    final startHour = int.parse(schedule['startH']!);
    final startMinute = int.parse(schedule['startM']!);
    final endHour = int.parse(schedule['endH']!);
    final endMinute = int.parse(schedule['endM']!);
    final start = startHour * 60 + startMinute;
    final end = endHour * 60 + endMinute;
    final currentSeconds = now.hour * 3600 + now.minute * 60 + now.second;
    final startSeconds = start * 60;
    final endSeconds = end * 60;

    if (startSeconds <= endSeconds) {
      return currentSeconds >= startSeconds && currentSeconds < endSeconds;
    }
    return currentSeconds >= startSeconds || currentSeconds < endSeconds;
  }
}
