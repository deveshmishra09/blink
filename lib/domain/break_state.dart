/// Scheduler state ported from BreakTimer `breaks.ts` module variables
/// (Study Table 4.1), plus the Android session and disable timer.
library;

enum BreakPhase {
  /// The prompt: grace then countdown (Study Table 4.3).
  strip,

  /// The break card counting down to [BreakSession.endTime].
  breaking,
}

/// One popup break on screen; the overlay renders it (PRD 3.4 BreakSession).
final class BreakSession {
  const BreakSession({
    required this.phase,
    required this.phaseStartedAt,
    required this.startedFromTray,
    required this.showSnooze,
    required this.showSkip,
    required this.timeSinceLastBreakSeconds,
    this.endTime,
    this.hidden = false,
    this.pausedAt,
  });

  factory BreakSession.fromJson(Map<String, Object?> json) => BreakSession(
    phase: BreakPhase.values.byName(json['phase']! as String),
    phaseStartedAt: _time(json['phaseStartedAt'])!,
    startedFromTray: json['startedFromTray']! as bool,
    showSnooze: json['showSnooze']! as bool,
    showSkip: json['showSkip']! as bool,
    timeSinceLastBreakSeconds: json['timeSinceLastBreakSeconds']! as int,
    endTime: _time(json['endTime']),
    hidden: json['hidden']! as bool,
    pausedAt: _time(json['pausedAt']),
  );

  /// Grace phase length before the countdown text appears.
  static const Duration grace = Duration(seconds: 60);

  /// Total strip length; the break starts automatically after it.
  static const Duration stripTotal = Duration(seconds: 120);

  final BreakPhase phase;
  final DateTime phaseStartedAt;

  /// Set in the [BreakPhase.breaking] phase.
  final DateTime? endTime;
  final bool startedFromTray;
  final bool showSnooze;
  final bool showSkip;
  final int timeSinceLastBreakSeconds;

  /// True while a call is in progress (FR-ENG-24, FR-ENG-25).
  final bool hidden;

  /// When a running break was paused by a call.
  final DateTime? pausedAt;

  BreakSession copyWith({
    BreakPhase? phase,
    DateTime? phaseStartedAt,
    DateTime? endTime,
    bool? hidden,
    DateTime? pausedAt,
    bool clearPausedAt = false,
  }) => BreakSession(
    phase: phase ?? this.phase,
    phaseStartedAt: phaseStartedAt ?? this.phaseStartedAt,
    startedFromTray: startedFromTray,
    showSnooze: showSnooze,
    showSkip: showSkip,
    timeSinceLastBreakSeconds: timeSinceLastBreakSeconds,
    endTime: endTime ?? this.endTime,
    hidden: hidden ?? this.hidden,
    pausedAt: clearPausedAt ? null : (pausedAt ?? this.pausedAt),
  );

  Map<String, Object?> toJson() => {
    'phase': phase.name,
    'phaseStartedAt': phaseStartedAt.millisecondsSinceEpoch,
    'startedFromTray': startedFromTray,
    'showSnooze': showSnooze,
    'showSkip': showSkip,
    'timeSinceLastBreakSeconds': timeSinceLastBreakSeconds,
    'endTime': endTime?.millisecondsSinceEpoch,
    'hidden': hidden,
    'pausedAt': pausedAt?.millisecondsSinceEpoch,
  };

  @override
  bool operator ==(Object other) =>
      other is BreakSession && _mapEquals(other.toJson(), toJson());

  @override
  int get hashCode => Object.hashAll(toJson().values);

  @override
  String toString() => 'BreakSession(${toJson()})';
}

final class BreakState {
  const BreakState({
    required this.lastCompletedBreakTime,
    this.breakTime,
    this.havingBreak = false,
    this.postponedCount = 0,
    this.idleStart,
    this.lockStart,
    this.lastTick,
    this.startedFromTray = false,
    this.currentBreakStartTime,
    this.session,
    this.disableEndTime,
  });

  /// State at engine start: "time since last break" starts at zero, as
  /// BreakTimer's module-load `lastCompletedBreakTime = new Date()`.
  factory BreakState.initial(DateTime now) =>
      BreakState(lastCompletedBreakTime: now);

  factory BreakState.fromJson(Map<String, Object?> json) => BreakState(
    lastCompletedBreakTime: _time(json['lastCompletedBreakTime'])!,
    breakTime: _time(json['breakTime']),
    havingBreak: json['havingBreak']! as bool,
    postponedCount: json['postponedCount']! as int,
    idleStart: _time(json['idleStart']),
    lockStart: _time(json['lockStart']),
    lastTick: _time(json['lastTick']),
    startedFromTray: json['startedFromTray']! as bool,
    currentBreakStartTime: _time(json['currentBreakStartTime']),
    session: switch (json['session']) {
      final Map<String, Object?> s => BreakSession.fromJson(s),
      _ => null,
    },
    disableEndTime: _time(json['disableEndTime']),
  );

  /// When the next break is due; null when none is scheduled.
  final DateTime? breakTime;
  final bool havingBreak;

  /// Snoozes and skips since the last completed cycle (E5).
  final int postponedCount;
  final DateTime? idleStart;
  final DateTime? lockStart;
  final DateTime? lastTick;
  final bool startedFromTray;
  final DateTime lastCompletedBreakTime;
  final DateTime? currentBreakStartTime;
  final BreakSession? session;

  /// End of a timed disable; persisted so it survives restarts (E17).
  final DateTime? disableEndTime;

  Map<String, Object?> toJson() => {
    'lastCompletedBreakTime': lastCompletedBreakTime.millisecondsSinceEpoch,
    'breakTime': breakTime?.millisecondsSinceEpoch,
    'havingBreak': havingBreak,
    'postponedCount': postponedCount,
    'idleStart': idleStart?.millisecondsSinceEpoch,
    'lockStart': lockStart?.millisecondsSinceEpoch,
    'lastTick': lastTick?.millisecondsSinceEpoch,
    'startedFromTray': startedFromTray,
    'currentBreakStartTime': currentBreakStartTime?.millisecondsSinceEpoch,
    'session': session?.toJson(),
    'disableEndTime': disableEndTime?.millisecondsSinceEpoch,
  };

  @override
  bool operator ==(Object other) =>
      other is BreakState && _mapEquals(other.toJson(), toJson());

  @override
  int get hashCode => Object.hash(
    lastCompletedBreakTime,
    breakTime,
    havingBreak,
    postponedCount,
    idleStart,
    lockStart,
    lastTick,
    startedFromTray,
    currentBreakStartTime,
    session,
    disableEndTime,
  );

  @override
  String toString() => 'BreakState(${toJson()})';
}

DateTime? _time(Object? ms) =>
    ms is int ? DateTime.fromMillisecondsSinceEpoch(ms) : null;

bool _mapEquals(Map<String, Object?> a, Map<String, Object?> b) {
  if (a.length != b.length) return false;
  for (final key in a.keys) {
    final x = a[key];
    final y = b[key];
    if (x is Map<String, Object?> && y is Map<String, Object?>) {
      if (!_mapEquals(x, y)) return false;
    } else if (x != y) {
      return false;
    }
  }
  return true;
}
