import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/settings.dart';
import 'providers.dart';

/// Settings apply as soon as they change (v2-final has no Save button).
///
/// Edits are chained so a fast run of taps reaches the engine in order, and
/// the provider shows the edited value at once.
extension SettingsEdits on WidgetRef {
  Settings? get settingsNow => read(savedSettingsProvider).value;

  Future<void> editSettings(Settings Function(Settings) change) {
    final current = settingsNow;
    if (current == null) return Future.value();
    return read(savedSettingsProvider.notifier).apply(change(current));
  }
}

/// Saves text after typing pauses, so each keystroke does not round-trip.
final class Debouncer {
  Debouncer([this.delay = const Duration(milliseconds: 500)]);

  final Duration delay;
  Timer? _timer;
  void Function()? _pending;

  void call(void Function() action) {
    _timer?.cancel();
    _pending = action;
    _timer = Timer(delay, flush);
  }

  /// Runs a pending action now (on dispose, so nothing typed is lost).
  void flush() {
    _timer?.cancel();
    final action = _pending;
    _pending = null;
    action?.call();
  }
}

/// A duration as the big value and unit the setpoint cards show.
(String, String) durationParts(int seconds) {
  if (seconds < 60) return ('$seconds', 'sec');
  final h = seconds ~/ 3600;
  final m = seconds % 3600 ~/ 60;
  final s = seconds % 60;
  String two(int v) => v.toString().padLeft(2, '0');
  if (h > 0) return (s == 0 ? '$h:${two(m)}' : '$h:${two(m)}:${two(s)}', 'h');
  if (s > 0) return ('$m:${two(s)}', 'min');
  return ('$m', 'min');
}

/// "28 min", "45 sec", "1 h 30 min" for sub-lines.
String durationLabel(int seconds) {
  final h = seconds ~/ 3600;
  final m = seconds % 3600 ~/ 60;
  final s = seconds % 60;
  return [
    if (h > 0) '$h h',
    if (m > 0) '$m min',
    if (s > 0 || seconds == 0) '$s sec',
  ].join(' ');
}

/// One step for the − and + buttons: a minute, or ten seconds under one.
int durationStep(int seconds, int direction) {
  final step = seconds < 60 || (seconds == 60 && direction < 0) ? 10 : 60;
  final next = direction > 0
      ? (seconds ~/ step + 1) * step
      : ((seconds + step - 1) ~/ step - 1) * step;
  return next.clamp(10, maxDurationSeconds);
}

String hhmm(int minutes) =>
    '${(minutes ~/ 60).toString().padLeft(2, '0')}:'
    '${(minutes % 60).toString().padLeft(2, '0')}';

String clockTime(DateTime t) =>
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

/// Sounds in the order Look lists them (None is the Sound switch).
const Map<SoundType, String> soundLabels = {
  SoundType.none: 'None',
  SoundType.nudge: 'Nudge',
  SoundType.pop: 'Pop',
  SoundType.chime: 'Chime',
  SoundType.blip: 'Blip',
  SoundType.gong: 'Gong',
};

/// The sound the Sound switch (Look) and the mute button (Home) bring
/// back; follows the last sound picked while the app runs.
SoundType lastSound = Settings.defaults.soundType;

/// "39 min", "1 h 5 min": how long something lasts, for titles.
String minutesLabel(Duration d) {
  final m = d.inMinutes < 1 ? 1 : d.inMinutes;
  if (m < 60) return '$m min';
  return m % 60 == 0 ? '${m ~/ 60} h' : '${m ~/ 60} h ${m % 60} min';
}

/// "13:12" or "1:05:09" for a count down.
String countdown(Duration d) {
  final s = d.inSeconds < 0 ? 0 : d.inSeconds;
  String two(int v) => v.toString().padLeft(2, '0');
  final h = s ~/ 3600;
  return h > 0
      ? '$h:${two(s % 3600 ~/ 60)}:${two(s % 60)}'
      : '${two(s ~/ 60)}:${two(s % 60)}';
}

/// The wall clock; tests override it.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);
