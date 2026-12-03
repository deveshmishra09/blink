/// Inputs to and effects from the break engine (PRD FR-ENG-1, FR-ENG-2).
library;

import 'break_state.dart';
import 'idle_state.dart';
import 'settings.dart';

sealed class EngineInput {
  const EngineInput(this.now);

  /// Wall-clock time of the input; the engine never reads the clock itself.
  final DateTime now;
}

/// One scheduler tick (every second while the screen is interactive).
final class Tick extends EngineInput {
  const Tick(super.now, {this.idle = IdleState.active, this.inCall = false});

  final IdleState idle;

  /// A telephone or VoIP call is ringing or in progress (FR-ENG-22).
  final bool inCall;
}

/// `initBreaks`: schedule if enabled (engine start).
final class InitBreaks extends EngineInput {
  const InitBreaks(super.now);
}

/// `SETTINGS_SET` from the Settings screen.
final class SaveSettings extends EngineInput {
  const SaveSettings(super.now, this.settings);

  final Settings settings;
}

/// Tray "Start break now" (also tile, shortcut, notification action).
final class StartBreakNow extends EngineInput {
  const StartBreakNow(super.now);
}

/// Strip "Snooze" button.
final class SnoozePressed extends EngineInput {
  const SnoozePressed(super.now);
}

/// Strip "Skip" button.
final class SkipPressed extends EngineInput {
  const SkipPressed(super.now);
}

/// Strip "Start" button.
final class StartPressed extends EngineInput {
  const StartPressed(super.now);
}

/// Break card "Cancel Break" / "End Break" button.
final class EndPressed extends EngineInput {
  const EndPressed(super.now);
}

/// The overlay disappeared without a button (permission revoked).
final class OverlayClosed extends EngineInput {
  const OverlayClosed(super.now);
}

/// Tray "Enable".
final class EnableBreaks extends EngineInput {
  const EnableBreaks(super.now);
}

/// Tray "Disable..." with a duration, or indefinitely when [duration] is null.
final class DisableBreaks extends EngineInput {
  const DisableBreaks(super.now, {this.duration});

  final Duration? duration;
}

/// Tray "Disable..." > "Rest of day" (until 23:59:59 local, E20).
final class DisableRestOfDay extends EngineInput {
  const DisableRestOfDay(super.now);
}

enum SoundCue { start, end }

sealed class Effect {
  const Effect();
}

/// Show the strip overlay for [session].
final class ShowStrip extends Effect {
  const ShowStrip(this.session);

  final BreakSession session;

  @override
  bool operator ==(Object other) =>
      other is ShowStrip && other.session == session;

  @override
  int get hashCode => session.hashCode;
}

/// Show (or switch the overlay to) the break card for [session].
/// [fullScreen] selects the backdrop window (Study Table 6.6).
final class ShowBreak extends Effect {
  const ShowBreak(this.session, {required this.fullScreen});

  final BreakSession session;
  final bool fullScreen;

  @override
  bool operator ==(Object other) =>
      other is ShowBreak &&
      other.session == session &&
      other.fullScreen == fullScreen;

  @override
  int get hashCode => Object.hash(session, fullScreen);
}

/// Remove the overlay temporarily (a call started).
final class HideOverlay extends Effect {
  const HideOverlay();

  @override
  bool operator ==(Object other) => other is HideOverlay;

  @override
  int get hashCode => 1;
}

/// Close the overlay with the exit animation; the break is over.
final class CloseOverlay extends Effect {
  const CloseOverlay();

  @override
  bool operator ==(Object other) => other is CloseOverlay;

  @override
  int get hashCode => 2;
}

final class PlaySound extends Effect {
  const PlaySound(this.type, this.cue, this.volume);

  final SoundType type;
  final SoundCue cue;
  final double volume;

  @override
  bool operator ==(Object other) =>
      other is PlaySound &&
      other.type == type &&
      other.cue == cue &&
      other.volume == volume;

  @override
  int get hashCode => Object.hash(type, cue, volume);

  @override
  String toString() => 'PlaySound(${type.wire}, ${cue.name}, $volume)';
}

/// Notification-mode break (FR-NOT-1).
final class ShowBreakNotification extends Effect {
  const ShowBreakNotification(this.title, this.body);

  final String title;
  final String body;

  @override
  bool operator ==(Object other) =>
      other is ShowBreakNotification &&
      other.title == title &&
      other.body == body;

  @override
  int get hashCode => Object.hash(title, body);
}

/// "Break automatically detected" notice (FR-NOT-2).
final class ShowIdleNotification extends Effect {
  const ShowIdleNotification(this.body);

  final String body;

  @override
  bool operator ==(Object other) =>
      other is ShowIdleNotification && other.body == body;

  @override
  int get hashCode => body.hashCode;
}

final class PersistSettings extends Effect {
  const PersistSettings(this.settings);

  final Settings settings;
}

final class SetAutoLaunch extends Effect {
  const SetAutoLaunch(this.enabled);

  final bool enabled;
}

/// A log line carrying BreakTimer's context strings (FR-ENG-21).
final class LogLine extends Effect {
  const LogLine(this.message);

  final String message;

  @override
  bool operator ==(Object other) =>
      other is LogLine && other.message == message;

  @override
  int get hashCode => message.hashCode;

  @override
  String toString() => 'LogLine($message)';
}

/// Result of one engine step.
typedef EngineResult = ({
  BreakState state,
  Settings settings,
  List<Effect> effects,
});
