import 'dart:async';
import 'dart:convert';

import '../domain/prompts.dart';
import '../domain/settings.dart';
import '../domain/status.dart';
import 'pigeon/messages.g.dart' as p;

/// Permission states shown in onboarding and the System tab (PRD 6.2).
typedef Permissions = ({
  bool notificationsRequired,
  bool notifications,
  bool overlay,
  bool batteryExempt,
  bool batteryRestricted,
});

typedef AppVersion = ({
  String versionName,
  int versionCode,
  String manufacturer,
  int sdkInt,
});

/// Everything the Settings, onboarding and Home UI needs from the engine and
/// the system, behind one interface so widgets are testable without a host.
abstract interface class UiBridge {
  Future<Settings> settings();
  Future<void> saveSettings(Settings settings);
  Future<bool> appInitialized();
  Future<void> setAppInitialized();
  Future<Status> status();
  Stream<Status> get statusChanges;
  Future<void> startBreakNow();
  Future<void> enableBreaks();

  /// Indefinitely when [minutes] is null.
  Future<void> disableBreaks(int? minutes);
  Future<void> disableRestOfDay();
  Future<void> previewSound(SoundType type, double volume);

  /// Stops a sound that is previewing.
  Future<void> stopPreview();
  Future<void> quit();
  Future<Permissions> permissions();
  Future<bool> requestNotifications();
  Future<void> openNotificationSettings();
  Future<void> openOverlaySettings();
  Future<void> openBatterySettings();

  /// Opens a web link outside Blink; false when nothing can open it.
  Future<bool> openUrl(String url);
  Future<AppVersion> appInfo();

  /// Reminder prompts' saved state (see `domain/prompts.dart`).
  Future<PromptState> promptState();
  Future<void> savePromptState(PromptState state);

  /// Home-screen widgets (Widgets.kt): whether the launcher can add one
  /// for the app, a request to add [kind], and the kinds already placed.
  Future<bool> canPinWidgets();
  Future<bool> pinWidget(String kind);
  Future<List<String>> placedWidgets();
  Future<String> initialRoute();

  /// Picks a JSON file and imports it (FR-SET-9); false when cancelled.
  Future<bool> importSettings();

  /// Saves the settings envelope to a file; false when cancelled.
  Future<bool> exportSettings();

  Future<void> shareLogs();
}

/// The bridge over the Kotlin hub, for MainActivity's engine.
final class PigeonUiBridge implements UiBridge, p.UiEvents {
  PigeonUiBridge({p.EngineCommands? engine, p.SystemApi? system})
    : _engine = engine ?? p.EngineCommands(),
      _system = system ?? p.SystemApi() {
    p.UiEvents.setUp(this);
  }

  final p.EngineCommands _engine;
  final p.SystemApi _system;
  final StreamController<Status> _status = StreamController.broadcast();

  // ---- UiEvents from the hub --------------------------------------------

  @override
  void onStatus(p.StatusMessage status) => _status.add(
    Status.fromJson(jsonDecode(status.statusJson) as Map<String, Object?>),
  );

  // Overlay events matter to the overlay engine only.
  @override
  void onOverlay(p.OverlayCommand command) {}

  @override
  void onOverlayHidden() {}

  @override
  void onOverlayClosing() {}

  // ---- UiBridge --------------------------------------------------------

  @override
  Future<Settings> settings() async => Settings.fromJson(
    jsonDecode(await _engine.getSettingsJson()) as Map<String, Object?>,
  );

  @override
  Future<void> saveSettings(Settings settings) =>
      _engine.saveSettingsJson(jsonEncode(settings.toJson()));

  @override
  Future<bool> appInitialized() => _engine.getAppInitialized();

  @override
  Future<void> setAppInitialized() => _engine.setAppInitialized();

  @override
  Future<Status> status() async {
    final message = await _engine.getStatus();
    return Status.fromJson(
      jsonDecode(message.statusJson) as Map<String, Object?>,
    );
  }

  @override
  Stream<Status> get statusChanges => _status.stream;

  @override
  Future<void> startBreakNow() => _engine.startBreakNow();

  @override
  Future<void> enableBreaks() => _engine.enableBreaks();

  @override
  Future<void> disableBreaks(int? minutes) => _engine.disableBreaks(minutes);

  @override
  Future<void> disableRestOfDay() => _engine.disableRestOfDay();

  @override
  Future<void> previewSound(SoundType type, double volume) =>
      _engine.previewSound(type.wire, volume);

  /// Playing "no sound" stops the one that plays (SoundPlayer stops the
  /// last sound before it looks for the next).
  @override
  Future<void> stopPreview() => _engine.previewSound(SoundType.none.wire, 0);

  @override
  Future<void> quit() => _engine.quit();

  @override
  Future<Permissions> permissions() async {
    final s = await _system.permissions();
    return (
      notificationsRequired: s.notificationsRequired,
      notifications: s.notifications,
      overlay: s.overlay,
      batteryExempt: s.batteryExempt,
      batteryRestricted: s.batteryRestricted,
    );
  }

  @override
  Future<bool> requestNotifications() => _system.requestNotifications();

  @override
  Future<void> openNotificationSettings() => _system.openNotificationSettings();

  @override
  Future<void> openOverlaySettings() => _system.openOverlaySettings();

  @override
  Future<void> openBatterySettings() => _system.openBatterySettings();

  @override
  Future<bool> openUrl(String url) => _system.openUrl(url);

  @override
  Future<AppVersion> appInfo() async {
    final a = await _system.appInfo();
    return (
      versionName: a.versionName,
      versionCode: a.versionCode,
      manufacturer: a.manufacturer,
      sdkInt: a.sdkInt,
    );
  }

  @override
  Future<String> initialRoute() => _system.initialRoute();

  @override
  Future<PromptState> promptState() async {
    final text = await _system.promptState();
    if (text == null) return const PromptState();
    try {
      return PromptState.fromJson(jsonDecode(text));
    } on FormatException {
      return const PromptState();
    }
  }

  @override
  Future<bool> canPinWidgets() => _system.canPinWidgets();

  @override
  Future<bool> pinWidget(String kind) => _system.pinWidget(kind);

  @override
  Future<List<String>> placedWidgets() => _system.placedWidgets();

  @override
  Future<void> savePromptState(PromptState state) =>
      _system.savePromptState(jsonEncode(state.toJson()));

  @override
  Future<bool> importSettings() async {
    final text = await _system.openJsonDocument();
    if (text == null) return false;
    await _engine.importSettingsJson(text);
    return true;
  }

  @override
  Future<bool> exportSettings() async => _system.saveJsonDocument(
    'blink-settings.json',
    await _engine.exportSettingsJson(),
  );

  @override
  Future<void> shareLogs() async =>
      _system.shareFiles(await _engine.logFiles());
}
