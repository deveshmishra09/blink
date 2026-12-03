import 'dart:convert';

import '../domain/engine_io.dart';
import '../domain/settings.dart';
import '../domain/status.dart';
import 'engine_driver.dart';

/// Overlay buttons (Study Table 6.4, 6.5).
enum OverlayButton { start, snooze, skip, end }

/// Tray, tile, shortcut and notification actions (Study Table 6.7).
enum ControlAction {
  startBreakNow('START_BREAK_NOW'),
  enable('ENABLE'),
  disable('DISABLE'),
  restOfDay('REST_OF_DAY'),
  quit('QUIT'),

  /// Fallback notification buttons when the overlay cannot be shown
  /// (FR-ENG-17).
  start('START'),
  snooze('SNOOZE'),
  skip('SKIP');

  const ControlAction(this.wire);

  final String wire;

  static ControlAction? fromWire(String wire) {
    for (final a in values) {
      if (a.wire == wire) return a;
    }
    return null;
  }
}

/// The engine side of every UI command, independent of the channel
/// (PRD Table 3.3). The Pigeon handler in `engine_main.dart` delegates here.
final class EngineCommands {
  EngineCommands(this.driver, {required this.onQuit});

  final EngineDriver driver;

  /// Stops the service after the driver has saved the quit.
  final Future<void> Function() onQuit;

  String settingsJson() => jsonEncode(driver.settings.toJson());

  /// Validates like the repository (fix E22): invalid fields keep their
  /// defaults and are logged.
  Future<void> saveSettingsJson(String json) => driver.saveSettings(
    Settings.fromJson(
      jsonDecode(json) as Map<String, Object?>,
      onInvalid: driver.log.warn,
    ),
  );

  bool get appInitialized => driver.appInitialized;

  Future<void> setAppInitialized() => driver.setAppInitialized();

  /// The current status, computed now if none was published yet.
  Future<Status> status() async {
    await driver.flush();
    return driver.status!;
  }

  Future<void> startBreakNow() => driver.dispatch(StartBreakNow.new);

  Future<void> enableBreaks() => driver.dispatch(EnableBreaks.new);

  Future<void> disableBreaks(int? minutes) => driver.dispatch(
    (now) => DisableBreaks(
      now,
      duration: minutes == null ? null : Duration(minutes: minutes),
    ),
  );

  Future<void> disableRestOfDay() => driver.dispatch(DisableRestOfDay.new);

  Future<void> overlayButton(OverlayButton button) =>
      driver.dispatch(switch (button) {
        OverlayButton.start => StartPressed.new,
        OverlayButton.snooze => SnoozePressed.new,
        OverlayButton.skip => SkipPressed.new,
        OverlayButton.end => EndPressed.new,
      });

  Future<void> overlayClosedExternally() => driver.dispatch(OverlayClosed.new);

  Future<void> control(ControlAction action, {int? minutes}) =>
      switch (action) {
        ControlAction.startBreakNow => startBreakNow(),
        ControlAction.enable => enableBreaks(),
        ControlAction.disable => disableBreaks(minutes),
        ControlAction.restOfDay => disableRestOfDay(),
        ControlAction.quit => quit(),
        ControlAction.start => overlayButton(OverlayButton.start),
        ControlAction.snooze => overlayButton(OverlayButton.snooze),
        ControlAction.skip => overlayButton(OverlayButton.skip),
      };

  /// Imports this app's export or a desktop BreakTimer `config.json`
  /// (FR-SET-9) and returns the settings now in force.
  Future<String> importSettingsJson(String json) async {
    final decoded = jsonDecode(json);
    if (decoded is! Map<String, Object?>) {
      throw const FormatException('Expected a JSON object');
    }
    final stored = driver.settingsRepository.decode(decoded);
    await driver.saveSettings(stored.settings);
    driver.log.info('Imported settings');
    return settingsJson();
  }

  String exportSettingsJson() =>
      const JsonEncoder.withIndent('  ')
          .convert(driver.settingsRepository.encode(driver.storedSettings));

  List<String> logFiles() => [for (final f in driver.log.files) f.path];

  Future<void> quit() async {
    await driver.quit();
    await onQuit();
  }
}
