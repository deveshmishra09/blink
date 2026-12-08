import 'package:blink/domain/break_engine.dart';
import 'package:blink/domain/break_state.dart';
import 'package:blink/domain/engine_io.dart';
import 'package:blink/domain/idle_state.dart';
import 'package:blink/domain/settings.dart';

/// Monday 2026-08-24 09:00 local, the date used by BreakTimer's own tests.
final DateTime monday9am = DateTime(2026, 8, 24, 9);

/// BreakTimer's timings and sound, which the parity scenarios assume
/// (Blink's own defaults are shorter and skip the warning strip: see
/// `Settings`).
const Settings desktopTimings = Settings(
  breakFrequencySeconds: 28 * 60,
  breakLengthSeconds: 2 * 60,
  soundType: SoundType.blip,
  breakSoundVolume: 1,
  immediatelyStartBreaks: false,
);

/// Settings for scheduler tests: working hours off so the clock can run.
const Settings anyTime = Settings(
  workingHoursEnabled: false,
  breakFrequencySeconds: 28 * 60,
  breakLengthSeconds: 2 * 60,
  soundType: SoundType.blip,
  breakSoundVolume: 1,
  immediatelyStartBreaks: false,
);

/// Drives [reduce] with a simulated clock and records every effect.
final class EngineHarness {
  EngineHarness([this.settings = anyTime, DateTime? start])
    : now = start ?? monday9am,
      state = BreakState.initial(start ?? monday9am);

  Settings settings;
  BreakState state;
  DateTime now;
  final List<Effect> effects = [];

  /// Effects produced by the most recent input.
  List<Effect> last = [];

  List<Effect> apply(EngineInput input) {
    final r = reduce(state, settings, input);
    state = r.state;
    settings = r.settings;
    last = r.effects;
    effects.addAll(r.effects);
    return r.effects;
  }

  List<Effect> init() => apply(InitBreaks(now));

  List<Effect> tick({IdleState idle = IdleState.active, bool inCall = false}) =>
      apply(Tick(now, idle: idle, inCall: inCall));

  /// Moves the clock without ticking (screen off, sleep).
  void jump(Duration d) => now = now.add(d);

  /// Ticks once per second for [d], like the 1 s interval.
  void run(
    Duration d, {
    IdleState idle = IdleState.active,
    bool inCall = false,
  }) {
    for (var i = 0; i < d.inSeconds; i++) {
      jump(const Duration(seconds: 1));
      tick(idle: idle, inCall: inCall);
    }
  }

  /// Runs until a strip or break appears, at most [limit].
  void runUntilBreak({Duration limit = const Duration(hours: 2)}) {
    for (var i = 0; i < limit.inSeconds; i++) {
      jump(const Duration(seconds: 1));
      tick();
      if (state.havingBreak) return;
    }
    throw StateError('no break within $limit');
  }

  List<String> get logs => [
    for (final e in effects)
      if (e is LogLine) e.message,
  ];

  Iterable<T> all<T extends Effect>() => effects.whereType<T>();

  Iterable<T> lastOf<T extends Effect>() => last.whereType<T>();

  int get secondsToNextBreak => state.breakTime!.difference(now).inSeconds;

  int get secondsSinceLastBreak =>
      now.difference(state.lastCompletedBreakTime).inSeconds;
}
