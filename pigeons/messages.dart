// Typed channels between the Flutter engines and the Kotlin host (PRD 3.4).
//
// Domain values (settings, status, break sessions) travel as JSON strings
// produced by lib/domain, so their schema is defined once, in Dart.
//
// Regenerate with: dart run pigeon --input pigeons/messages.dart
import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartOut: 'lib/platform/pigeon/messages.g.dart',
    kotlinOut:
        'android/app/src/main/kotlin/com/devzshx/blink/pigeon/Messages.g.kt',
    kotlinOptions: KotlinOptions(package: 'com.devzshx.blink.pigeon'),
    copyrightHeader: 'pigeons/copyright.txt',
  ),
)
enum OverlayAction { start, snooze, skip, end }

enum OverlayKind { strip, breaking }

/// What the overlay must show.
class OverlayCommand {
  OverlayCommand({
    required this.kind,
    required this.sessionJson,
    required this.settingsJson,
    required this.fullScreen,
  });

  OverlayKind kind;
  String sessionJson;
  String settingsJson;

  /// Break phase with backdrop: full screen, touches blocked.
  bool fullScreen;
}

/// Status for the notification, tile and Home.
class StatusMessage {
  StatusMessage({
    required this.statusJson,
    required this.headline,
    required this.breaksEnabled,
    required this.canStartBreakNow,
    this.compactText,
    this.widgetJson,
  });

  String statusJson;

  /// The home-screen widgets' model (domain/widget_model.dart), as JSON.
  String? widgetJson;
  String headline;
  String? compactText;
  bool breaksEnabled;
  bool canStartBreakNow;
}

// ---- UI engines (Settings activity, overlay) to the Kotlin hub ---------

/// Called by UI engines; the hub forwards each call to [EngineCommandHandler]
/// in the engine isolate, starting the service first if needed.
@HostApi()
abstract class EngineCommands {
  @asyncCallback
  String getSettingsJson();

  @asyncCallback
  void saveSettingsJson(String json);

  @asyncCallback
  bool getAppInitialized();

  @asyncCallback
  void setAppInitialized();

  @asyncCallback
  StatusMessage getStatus();

  @asyncCallback
  void startBreakNow();

  @asyncCallback
  void enableBreaks();

  /// Disable for [minutes], or indefinitely when null.
  @asyncCallback
  void disableBreaks(int? minutes);

  @asyncCallback
  void disableRestOfDay();

  @asyncCallback
  void overlayAction(OverlayAction action);

  @asyncCallback
  void previewSound(String soundType, double volume);

  @asyncCallback
  String importSettingsJson(String json);

  @asyncCallback
  String exportSettingsJson();

  @asyncCallback
  List<String> logFiles();

  @asyncCallback
  void quit();
}

/// Implemented by the engine isolate; same contract as [EngineCommands].
@FlutterApi()
abstract class EngineCommandHandler {
  @async
  String getSettingsJson();

  @async
  void saveSettingsJson(String json);

  @async
  bool getAppInitialized();

  @async
  void setAppInitialized();

  @async
  StatusMessage getStatus();

  @async
  void startBreakNow();

  @async
  void enableBreaks();

  @async
  void disableBreaks(int? minutes);

  @async
  void disableRestOfDay();

  @async
  void overlayAction(OverlayAction action);

  @async
  void previewSound(String soundType, double volume);

  @async
  String importSettingsJson(String json);

  @async
  String exportSettingsJson();

  @async
  List<String> logFiles();

  @async
  void quit();
}

/// Events broadcast by the hub to every UI engine (like sendIpc).
@FlutterApi()
abstract class UiEvents {
  void onStatus(StatusMessage status);

  void onOverlay(OverlayCommand command);

  void onOverlayHidden();

  void onOverlayClosing();
}

// ---- Engine isolate to the Kotlin platform layer ----------------------

@HostApi()
abstract class PlatformEffects {
  /// The engine is running; queued commands may be delivered.
  void engineReady();

  void showOverlay(OverlayCommand command);

  void hideOverlay();

  void closeOverlay();

  void playSound(
    String soundType,
    bool isStart,
    double volume,
    bool silencedAllowed,
  );

  void showBreakNotification(String title, String body);

  void showIdleNotification(String body);

  void updateStatus(StatusMessage status);

  void setAutoLaunch(bool enabled);

  /// Directory for settings.json, runtime.json and logs.
  String filesDir();

  /// `Settings.Global.BOOT_COUNT`, binding runtime.json to one boot.
  int bootCount();

  /// Current screen, keyguard and call state.
  DeviceState deviceState();

  /// The engine asked to stop (Quit).
  void stopService();
}

class DeviceState {
  DeviceState({
    required this.interactive,
    required this.locked,
    required this.inCall,
  });

  bool interactive;
  bool locked;
  bool inCall;
}

/// Signals from the platform into the engine isolate.
@FlutterApi()
abstract class PlatformSignals {
  @async
  void onDeviceState(DeviceState state);

  /// The overlay disappeared without a button press.
  @async
  void onOverlayClosedExternally();

  /// A tile, shortcut or notification action: START_BREAK_NOW, ENABLE,
  /// DISABLE (minutes, or null for indefinitely), REST_OF_DAY, QUIT.
  @async
  void onControlAction(String action, int? minutes);
}

// ---- UI engine (MainActivity) to Android system screens ---------------

class PermissionState {
  PermissionState({
    required this.notificationsRequired,
    required this.notifications,
    required this.overlay,
    required this.batteryExempt,
    required this.batteryRestricted,
  });

  /// Android 13 and later ask for notification permission at run time.
  bool notificationsRequired;
  bool notifications;
  bool overlay;
  bool batteryExempt;

  /// Battery use set to Restricted (Samsung: deep sleeping): Android will not let Blink run in the background.
  bool batteryRestricted;
}

class AppInfo {
  AppInfo({
    required this.versionName,
    required this.versionCode,
    required this.manufacturer,
    required this.sdkInt,
  });

  String versionName;
  int versionCode;
  String manufacturer;
  int sdkInt;
}

/// Implemented by MainActivity (PRD 6.2, FR-BG-20).
@HostApi()
abstract class SystemApi {
  PermissionState permissions();

  /// Shows the runtime prompt; true when granted.
  @asyncCallback
  bool requestNotifications();

  void openNotificationSettings();

  void openOverlaySettings();

  void openBatterySettings();

  /// Opens [url] in the browser (or the app that handles it); false when
  /// nothing on the phone can open it.
  bool openUrl(String url);

  AppInfo appInfo();

  /// "home" or "settings" from the latest intent, given once; "home" after.
  String initialRoute();

  /// Lets the user pick a JSON file; its text, or null when cancelled.
  @asyncCallback
  String? openJsonDocument();

  /// Lets the user choose where to save [content]; false when cancelled.
  @asyncCallback
  bool saveJsonDocument(String fileName, String content);

  /// Opens the share sheet for app-private files (logs).
  void shareFiles(List<String> paths);

  /// The in-app reminders' state (rate, battery) as JSON; null before the
  /// first save. Kept in the UI's own preferences, not settings.json, so it
  /// is never exported with the settings.
  String? promptState();

  void savePromptState(String json);

  /// Whether the launcher lets apps add widgets (requestPinAppWidget).
  bool canPinWidgets();

  /// Asks the launcher to add widget [kind] (NEXT, MASCOT, BAR, QUIET,
  /// TOGGLE or DAY); false when it refused. The launcher shows its own
  /// confirmation.
  bool pinWidget(String kind);

  /// One entry per widget on the home screen, by kind.
  List<String> placedWidgets();
}

// ---- Overlay engine to its window (OverlayController) ------------------

/// Implemented by OverlayController for the overlay engine (PRD 6.4).
@HostApi()
abstract class OverlayHost {
  /// The command to render now; null when the overlay is closing.
  OverlayCommand? current();

  /// The exit animation finished; the window can be removed (FR-OVL-7).
  void closed();
}
