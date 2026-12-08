import 'dart:convert';

import '../application/engine_commands.dart';
import '../application/engine_driver.dart';
import '../domain/break_state.dart';
import '../domain/engine_io.dart';
import '../domain/idle_state.dart';
import '../domain/settings.dart';
import '../domain/status.dart';
import '../domain/widget_model.dart';
import 'pigeon/messages.g.dart' as p;

/// Performs engine effects through the Kotlin host (PRD 3.4).
final class PigeonEnginePlatform implements EnginePlatform {
  PigeonEnginePlatform(this.host);

  final p.PlatformEffects host;

  /// Read when an effect needs the current settings (overlay, sound).
  late Settings Function() settings;

  @override
  Future<void> perform(Effect effect) => switch (effect) {
    ShowStrip(:final session) => host.showOverlay(
      overlayCommand(session, settings(), fullScreen: false),
    ),
    ShowBreak(:final session, :final fullScreen) => host.showOverlay(
      overlayCommand(session, settings(), fullScreen: fullScreen),
    ),
    HideOverlay() => host.hideOverlay(),
    CloseOverlay() => host.closeOverlay(),
    PlaySound(:final type, :final cue, :final volume) => host.playSound(
      type.wire,
      cue == SoundCue.start,
      volume,
      settings().playSoundsWhenSilenced,
    ),
    ShowBreakNotification(:final title, :final body) =>
      host.showBreakNotification(title, body),
    ShowIdleNotification(:final body) => host.showIdleNotification(body),
    SetAutoLaunch(:final enabled) => host.setAutoLaunch(enabled),
    // Handled by the driver itself.
    PersistSettings() || LogLine() => Future.value(),
  };

  @override
  Future<void> updateStatus(Status status, WidgetModel widget) =>
      host.updateStatus(statusMessage(status, widget: widget));
}

p.OverlayCommand overlayCommand(
  BreakSession session,
  Settings settings, {
  required bool fullScreen,
}) => p.OverlayCommand(
  kind: session.phase == BreakPhase.strip
      ? p.OverlayKind.strip
      : p.OverlayKind.breaking,
  sessionJson: jsonEncode(session.toJson()),
  settingsJson: jsonEncode(settings.toJson()),
  fullScreen: fullScreen,
);

p.StatusMessage statusMessage(Status status, {WidgetModel? widget}) =>
    p.StatusMessage(
      statusJson: jsonEncode(status.toJson()),
      widgetJson: widget == null ? null : jsonEncode(widget.toJson()),
      headline: status.headline,
      compactText: status.compactText,
      breaksEnabled: status.breaksEnabled,
      canStartBreakNow: status.canStartBreakNow,
    );

/// Table 4.3: keyguard locked means `locked`, otherwise `active`.
IdleState idleOf(p.DeviceState state) =>
    state.locked ? IdleState.locked : IdleState.active;

/// Answers UI commands forwarded by the hub.
final class PigeonCommandHandler implements p.EngineCommandHandler {
  PigeonCommandHandler(this.commands, this.host);

  final EngineCommands commands;
  final p.PlatformEffects host;

  @override
  Future<String> getSettingsJson() async => commands.settingsJson();

  @override
  Future<void> saveSettingsJson(String json) => commands.saveSettingsJson(json);

  @override
  Future<bool> getAppInitialized() async => commands.appInitialized;

  @override
  Future<void> setAppInitialized() => commands.setAppInitialized();

  @override
  Future<p.StatusMessage> getStatus() async =>
      statusMessage(await commands.status());

  @override
  Future<void> startBreakNow() => commands.startBreakNow();

  @override
  Future<void> enableBreaks() => commands.enableBreaks();

  @override
  Future<void> disableBreaks(int? minutes) => commands.disableBreaks(minutes);

  @override
  Future<void> disableRestOfDay() => commands.disableRestOfDay();

  @override
  Future<void> overlayAction(p.OverlayAction action) =>
      commands.overlayButton(switch (action) {
        p.OverlayAction.start => OverlayButton.start,
        p.OverlayAction.snooze => OverlayButton.snooze,
        p.OverlayAction.skip => OverlayButton.skip,
        p.OverlayAction.end => OverlayButton.end,
      });

  /// Settings preview plays even when silenced: the user pressed play.
  @override
  Future<void> previewSound(String soundType, double volume) =>
      host.playSound(soundType, true, volume, true);

  @override
  Future<String> importSettingsJson(String json) =>
      commands.importSettingsJson(json);

  @override
  Future<String> exportSettingsJson() async => commands.exportSettingsJson();

  @override
  Future<List<String>> logFiles() async => commands.logFiles();

  @override
  Future<void> quit() => commands.quit();
}

/// Screen, keyguard, call and control signals from the host.
final class PigeonSignalHandler implements p.PlatformSignals {
  PigeonSignalHandler(this.driver, this.commands);

  final EngineDriver driver;
  final EngineCommands commands;

  @override
  Future<void> onDeviceState(p.DeviceState state) async {
    await driver.setDevice(
      interactive: state.interactive,
      idle: idleOf(state),
      inCall: state.inCall,
    );
  }

  @override
  Future<void> onOverlayClosedExternally() =>
      commands.overlayClosedExternally();

  @override
  Future<void> onControlAction(String action, int? minutes) async {
    final parsed = ControlAction.fromWire(action);
    if (parsed == null) {
      driver.log.warn('Unknown control action $action');
      return;
    }
    await commands.control(parsed, minutes: minutes);
  }
}
