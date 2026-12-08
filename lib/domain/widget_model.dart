/// What Blink's home-screen widgets show, computed by the engine with the
/// status so the Android widgets only lay out text (no rules in Kotlin).
///
/// Widgets (approved proposal 2): A Next break, B Mascot, C Quick bar,
/// D Quiet, E Toggle, F Day. They look ahead, never back: no break tally.
library;

import 'settings.dart';
import 'status.dart';
import 'working_hours.dart';

enum WidgetMode {
  /// Counting toward the next break.
  counting,

  /// A break (or its warning strip) is on now.
  breaking,

  /// Disabled, for a time or until enabled.
  paused,

  /// Disabled for the rest of today (F's Off today).
  offToday,

  /// Enabled, but outside working hours.
  outside,
}

final class WidgetModel {
  const WidgetModel({
    required this.mode,
    required this.minutes,
    required this.fraction,
    required this.nextAt,
    required this.rhythm,
    required this.backAt,
    required this.dayTitle,
    required this.daySub,
    required this.canStart,
    required this.accent,
    required this.onAccent,
    required this.theme,
  });

  final WidgetMode mode;

  /// Whole minutes to the next break, rounded up; null unless counting.
  final int? minutes;

  /// Share of the interval already counted, 0 to 1 (A's arc fills toward
  /// the break).
  final double fraction;

  /// "14:32", the next break's clock time; empty unless counting.
  final String nextAt;

  /// "Every 20 min · 20 s".
  final String rhythm;

  /// When breaks come back while paused or outside hours ("15:30",
  /// "09:00 Wednesday"); empty when unknown (disabled until enabled).
  final String backAt;

  /// F's two lines.
  final String dayTitle;
  final String daySub;

  final bool canStart;

  /// The Highlight colour and the text drawn on it (ARGB).
  final int accent;
  final int onAccent;

  /// Settings.appTheme wire value: DEVICE, LIGHT or DARK.
  final String theme;

  bool get enabled =>
      mode == WidgetMode.counting ||
      mode == WidgetMode.breaking ||
      mode == WidgetMode.outside;

  /// One line for B and C.
  String get headline => switch (mode) {
    WidgetMode.counting =>
      minutes == null
          ? 'Next break soon'
          : 'Next break in ${minutes == 1 ? '1 min' : '$minutes min'}',
    WidgetMode.breaking => 'Break in progress',
    WidgetMode.paused =>
      backAt.isEmpty ? 'Breaks paused' : 'Paused until $backAt',
    WidgetMode.offToday => 'Off today',
    WidgetMode.outside =>
      backAt.isEmpty ? 'Outside working hours' : 'Back at $backAt',
  };

  Map<String, Object?> toJson() => {
    'mode': mode.name,
    'minutes': minutes,
    'fraction': fraction,
    'nextAt': nextAt,
    'rhythm': rhythm,
    'backAt': backAt,
    'dayTitle': dayTitle,
    'daySub': daySub,
    'canStart': canStart,
    'enabled': enabled,
    'headline': headline,
    'accent': accent,
    'onAccent': onAccent,
    'theme': theme,
  };

  @override
  bool operator ==(Object other) =>
      other is WidgetModel && _same(other.toJson(), toJson());

  @override
  int get hashCode => Object.hashAll(toJson().values);

  static bool _same(Map<String, Object?> a, Map<String, Object?> b) =>
      a.length == b.length && a.keys.every((k) => a[k] == b[k]);
}

/// "14:32".
String _hm(DateTime t) =>
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

const _weekdays = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

/// "15:30" today, "09:00 Wed" another day: short, for small widgets.
String _when(DateTime at, DateTime now) {
  final sameDay =
      at.year == now.year && at.month == now.month && at.day == now.day;
  return sameDay
      ? _hm(at)
      : '${_hm(at)} ${_weekdays[at.weekday - 1].substring(0, 3)}';
}

String _length(int seconds) => seconds < 60
    ? '$seconds s'
    : seconds % 60 == 0
    ? '${seconds ~/ 60} min'
    : '${seconds ~/ 60} min ${seconds % 60} s';

String _interval(int seconds) {
  final m = (seconds / 60).round();
  if (m < 60 || m % 60 != 0) return '$m min';
  return m == 60 ? '1 hour' : '${m ~/ 60} hours';
}

/// The end of today's last working range ("21:00"), or null when today has
/// none or working hours are off.
String? _todayEnd(DateTime now, Settings s) {
  if (!s.workingHoursEnabled) return null;
  final day = s.hoursFor(Weekday.of(now));
  if (!day.enabled || day.ranges.isEmpty) return null;
  final end = day.ranges
      .map((r) => r.toMinutes)
      .reduce((a, b) => a > b ? a : b);
  return '${(end ~/ 60).toString().padLeft(2, '0')}:${(end % 60).toString().padLeft(2, '0')}';
}

WidgetModel widgetModelOf(Status st, Settings s, DateTime now) {
  final weekday = _weekdays[now.weekday - 1];
  final until = st.disabledUntil;
  // Rest of day disables to 23:59:59 (DisableRestOfDay).
  final offToday =
      !st.breaksEnabled &&
      until != null &&
      until.hour == 23 &&
      until.minute == 59 &&
      until.day == now.day;
  final mode = st.havingBreak
      ? WidgetMode.breaking
      : offToday
      ? WidgetMode.offToday
      : !st.breaksEnabled
      ? WidgetMode.paused
      : st.outsideWorkingHours
      ? WidgetMode.outside
      : WidgetMode.counting;

  final next = st.nextBreakAt;
  final freq = st.breakFrequencySeconds ?? s.breakFrequencySeconds;
  int? minutes;
  var fraction = 0.0;
  if (mode == WidgetMode.counting && next != null) {
    final left = next.difference(now).inSeconds;
    minutes = left <= 0 ? 0 : (left / 60).ceil();
    fraction = freq <= 0 ? 0 : (1 - left / freq).clamp(0.0, 1.0);
  }

  final String backAt;
  switch (mode) {
    case WidgetMode.paused:
      backAt = until == null ? '' : _when(until, now);
    case WidgetMode.offToday:
      final start = nextWorkingStart(
        DateTime(now.year, now.month, now.day + 1),
        s,
      );
      backAt = start == null ? 'Tomorrow' : _when(start, now);
    case WidgetMode.outside:
      backAt = st.resumesAt == null ? '' : _when(st.resumesAt!, now);
    case WidgetMode.counting || WidgetMode.breaking:
      backAt = '';
  }

  final end = _todayEnd(now, s);
  final (dayTitle, daySub) = switch (mode) {
    WidgetMode.offToday => (
      'Off today',
      backAt == 'Tomorrow' ? 'Back tomorrow' : 'Back at $backAt',
    ),
    WidgetMode.paused => (
      'Breaks paused',
      backAt.isEmpty ? 'Until you turn them on' : 'Back at $backAt',
    ),
    WidgetMode.outside => (
      'Outside working hours',
      backAt.isEmpty ? 'Working hours · $weekday' : 'Back at $backAt',
    ),
    _ => (
      end == null ? 'Breaks on today' : 'Breaks until $end',
      s.workingHoursEnabled
          ? 'Working hours · $weekday'
          : 'Every day · $weekday',
    ),
  };

  return WidgetModel(
    mode: mode,
    minutes: minutes,
    fraction: fraction,
    nextAt: mode == WidgetMode.counting && next != null ? _hm(next) : '',
    rhythm: 'Every ${_interval(freq)} · ${_length(s.breakLengthSeconds)}',
    backAt: backAt,
    dayTitle: dayTitle,
    daySub: daySub,
    canStart: st.canStartBreakNow,
    accent: s.highlightColor.argb,
    onAccent: s.highlightColor.onArgb,
    theme: s.appTheme.wire,
  );
}
