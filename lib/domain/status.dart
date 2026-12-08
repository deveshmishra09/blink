/// What BreakTimer's tray shows, as a pure value (PRD FR-ENG-5, fix E15).
///
/// Rendered by the status notification, the Quick Settings tile and Home.
library;

import 'break_state.dart';
import 'formatting.dart';
import 'idle_state.dart';
import 'settings.dart';
import 'working_hours.dart';

final class Status {
  const Status({
    required this.lines,
    required this.headline,
    required this.compactText,
    required this.breaksEnabled,
    required this.havingBreak,
    required this.canStartBreakNow,
    this.nextBreakAt,
    this.breakFrequencySeconds,
    this.disabledUntil,
    this.outsideWorkingHours = false,
    this.resumesAt,
  });

  factory Status.fromJson(Map<String, Object?> json) => Status(
    lines: (json['lines']! as List<Object?>).cast<String>(),
    headline: json['headline']! as String,
    compactText: json['compactText'] as String?,
    breaksEnabled: json['breaksEnabled']! as bool,
    havingBreak: json['havingBreak']! as bool,
    canStartBreakNow: json['canStartBreakNow']! as bool,
    nextBreakAt: _time(json['nextBreakAt']),
    breakFrequencySeconds: json['breakFrequencySeconds'] as int?,
    disabledUntil: _time(json['disabledUntil']),
    outsideWorkingHours: json['outsideWorkingHours'] as bool? ?? false,
    resumesAt: _time(json['resumesAt']),
  );

  static DateTime? _time(Object? ms) =>
      ms is int ? DateTime.fromMillisecondsSinceEpoch(ms) : null;

  /// Tray status lines in menu order (Study Table 6.7), only the visible ones.
  final List<String> lines;

  /// One line for the notification title (FR-NOT-3 priority order).
  final String headline;

  /// The macOS menu-bar title equivalent, or null when hidden (Study 6.8).
  final String? compactText;

  final bool breaksEnabled;
  final bool havingBreak;
  final bool canStartBreakNow;

  /// When the next break is due, while Blink counts towards it (Home dial).
  final DateTime? nextBreakAt;

  /// The interval the dial measures against.
  final int? breakFrequencySeconds;

  /// When a timed disable ends.
  final DateTime? disabledUntil;

  final bool outsideWorkingHours;

  /// When working hours next begin, while outside them.
  final DateTime? resumesAt;

  Map<String, Object?> toJson() => {
    'lines': lines,
    'headline': headline,
    'compactText': compactText,
    'breaksEnabled': breaksEnabled,
    'havingBreak': havingBreak,
    'canStartBreakNow': canStartBreakNow,
    'nextBreakAt': nextBreakAt?.millisecondsSinceEpoch,
    'breakFrequencySeconds': breakFrequencySeconds,
    'disabledUntil': disabledUntil?.millisecondsSinceEpoch,
    'outsideWorkingHours': outsideWorkingHours,
    'resumesAt': resumesAt?.millisecondsSinceEpoch,
  };

  @override
  bool operator ==(Object other) =>
      other is Status &&
      other.headline == headline &&
      other.compactText == compactText &&
      other.breaksEnabled == breaksEnabled &&
      other.havingBreak == havingBreak &&
      other.canStartBreakNow == canStartBreakNow &&
      other.nextBreakAt == nextBreakAt &&
      other.breakFrequencySeconds == breakFrequencySeconds &&
      other.disabledUntil == disabledUntil &&
      other.outsideWorkingHours == outsideWorkingHours &&
      other.resumesAt == resumesAt &&
      other.lines.join('\n') == lines.join('\n');

  @override
  int get hashCode => Object.hash(
    headline,
    compactText,
    breaksEnabled,
    havingBreak,
    canStartBreakNow,
    lines.join('\n'),
    nextBreakAt,
    disabledUntil,
    resumesAt,
  );

  @override
  String toString() => 'Status($headline, $compactText, $lines)';
}

/// The desktop `checkIdle` without its side effect on `lockStart`.
bool _isIdle(
  BreakState state,
  Settings settings,
  DateTime now,
  IdleState idle,
) {
  if (idle == IdleState.locked) {
    final start = state.lockStart;
    if (start == null) return false;
    final reset = settings.idleResetLengthSeconds == 0
        ? 1
        : settings.idleResetLengthSeconds;
    return (now.difference(start).inMilliseconds.abs() / 1000).round() > reset;
  }
  return settings.idleResetEnabled && idle == IdleState.idle;
}

Status computeStatus(
  BreakState state,
  Settings settings,
  DateTime now, {
  IdleState idle = IdleState.active,
}) {
  final inHours = inWorkingHoursAt(now, settings);
  final enabled = settings.breaksEnabled;
  final having = state.havingBreak;
  final breakTime = state.breakTime;
  final disableEnd = state.disableEndTime;

  final nextBreak = breakTime != null && inHours && enabled && !having
      ? nextBreakLabel(breakTime.difference(now).inMinutes)
      : null;
  final disabledFor = disableEnd != null && !enabled
      ? 'Disabled for ${disableRemaining(disableEnd.difference(now).inMilliseconds)}'
      : null;
  final outside = !inHours ? 'Outside of working hours' : null;
  final idleLine = _isIdle(state, settings, now, idle) ? 'Idle' : null;

  final lines = [?nextBreak, ?disabledFor, ?outside, ?idleLine];

  final headline =
      nextBreak ??
      disabledFor ??
      outside ??
      (!enabled ? 'Breaks disabled' : null) ??
      (having ? 'Break in progress' : null) ??
      idleLine ??
      'Breaks enabled';

  // Labelled, so the two modes read differently: a bare "25m" next to
  // "Next break in 25 minutes" looked the same in both.
  String? compact;
  if (settings.trayTextEnabled && enabled && inHours && !having) {
    switch (settings.trayTextMode) {
      case TrayTextMode.timeToNextBreak:
        if (breakTime != null) {
          final left = breakTime.difference(now).inSeconds;
          compact = '${compactDuration(left < 0 ? 0 : left)} left';
        }
      case TrayTextMode.timeSinceLastBreak:
        compact =
            '${compactDuration(now.difference(state.lastCompletedBreakTime).inSeconds)} '
            'since break';
    }
  }

  return Status(
    lines: lines,
    headline: headline,
    compactText: compact,
    breaksEnabled: enabled,
    havingBreak: having,
    canStartBreakNow: !having,
    nextBreakAt: nextBreak != null ? breakTime : null,
    breakFrequencySeconds: settings.breakFrequencySeconds,
    disabledUntil: !enabled ? disableEnd : null,
    outsideWorkingHours: !inHours,
    resumesAt: !inHours ? nextWorkingStart(now, settings) : null,
  );
}
