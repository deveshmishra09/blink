import 'dart:async';

import 'package:blink/domain/prompts.dart';
import 'package:blink/domain/settings.dart';
import 'package:blink/domain/status.dart';
import 'package:blink/platform/ui_bridge.dart';
import 'package:blink/presentation/app.dart';
import 'package:blink/presentation/providers.dart';
import 'package:blink/presentation/theme.dart';
import 'package:blink/presentation/widgets/toast.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const Status runningStatus = Status(
  lines: ['Next break in 25 minutes'],
  headline: 'Next break in 25 minutes',
  compactText: '25m',
  breaksEnabled: true,
  havingBreak: false,
  canStartBreakNow: true,
);

final class FakeBridge implements UiBridge {
  FakeBridge({
    this.saved = Settings.defaults,
    this.initialized = true,
    this.currentStatus = runningStatus,
    this.perms = (
      notificationsRequired: true,
      notifications: true,
      overlay: true,
      batteryExempt: true,
      batteryRestricted: false,
    ),
    this.route = 'home',
  });

  Settings saved;
  bool initialized;
  Status currentStatus;
  Permissions perms;
  String route;
  final List<String> calls = [];
  final StreamController<Status> statuses = StreamController.broadcast();

  Future<void> close() => statuses.close();

  @override
  Future<Settings> settings() async => saved;

  @override
  Future<void> saveSettings(Settings settings) async {
    calls.add('save');
    saved = settings;
  }

  @override
  Future<bool> appInitialized() async => initialized;

  @override
  Future<void> setAppInitialized() async {
    calls.add('setAppInitialized');
    initialized = true;
  }

  @override
  Future<Status> status() async => currentStatus;

  @override
  Stream<Status> get statusChanges => statuses.stream;

  @override
  Future<void> startBreakNow() async => calls.add('startBreakNow');

  @override
  Future<void> enableBreaks() async => calls.add('enable');

  @override
  Future<void> disableBreaks(int? minutes) async =>
      calls.add('disable $minutes');

  @override
  Future<void> disableRestOfDay() async => calls.add('restOfDay');

  @override
  Future<void> previewSound(SoundType type, double volume) async =>
      calls.add('preview ${type.wire} $volume');

  @override
  Future<void> stopPreview() async => calls.add('stop preview');

  @override
  Future<void> quit() async => calls.add('quit');

  @override
  Future<Permissions> permissions() async => perms;

  @override
  Future<bool> requestNotifications() async {
    calls.add('requestNotifications');
    perms = (
      notificationsRequired: true,
      notifications: true,
      overlay: perms.overlay,
      batteryExempt: perms.batteryExempt,
      batteryRestricted: perms.batteryRestricted,
    );
    return true;
  }

  @override
  Future<void> openNotificationSettings() async =>
      calls.add('openNotificationSettings');

  @override
  Future<void> openOverlaySettings() async => calls.add('openOverlaySettings');

  @override
  Future<void> openBatterySettings() async => calls.add('openBatterySettings');

  @override
  Future<bool> openUrl(String url) async {
    calls.add('openUrl $url');
    return true;
  }

  @override
  Future<AppVersion> appInfo() async => (
    versionName: '1.0.0',
    versionCode: 1,
    manufacturer: 'Xiaomi',
    sdkInt: 36,
  );

  @override
  Future<String> initialRoute() async => route;

  /// What the next import or export does: true succeeds, false cancels,
  /// null throws.
  bool? fileResult = true;

  @override
  Future<bool> importSettings() async {
    calls.add('import');
    if (fileResult == null) throw const FormatException('bad file');
    return fileResult!;
  }

  @override
  Future<bool> exportSettings() async {
    calls.add('export');
    return fileResult ?? false;
  }

  @override
  Future<void> shareLogs() async => calls.add('shareLogs');

  /// Reminder state; tests set it to make a prompt due.
  PromptState prompts = const PromptState();

  @override
  Future<PromptState> promptState() async => prompts;

  @override
  Future<void> savePromptState(PromptState state) async => prompts = state;

  /// Home-screen widgets: whether pinning works, and the kinds placed.
  bool canPin = true;
  List<String> placed = ['NEXT'];

  @override
  Future<bool> canPinWidgets() async => canPin;

  @override
  Future<bool> pinWidget(String kind) async {
    calls.add('pinWidget $kind');
    // As if the user confirmed in the launcher's dialog.
    placed = [...placed, kind];
    return true;
  }

  @override
  Future<List<String>> placedWidgets() async => placed;
}

/// Pumps [child] (or the whole app) with [bridge].
Future<void> pumpWith(
  WidgetTester tester,
  FakeBridge bridge, {
  Widget? child,
  Size size = const Size(1080, 2400),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 2.5;
  addTearDown(tester.view.reset);
  // Not awaited: a still-mounted listener would keep close() pending.
  addTearDown(() => unawaited(bridge.close()));
  await tester.pumpWidget(
    ProviderScope(
      overrides: [uiBridgeProvider.overrideWithValue(bridge)],
      retry: (_, _) => null,
      child: child == null
          ? const BlinkApp()
          : MaterialApp(
              theme: blinkTheme(Brightness.light),
              builder: (context, child) => BlinkToastHost.over(child!),
              home: child,
            ),
    ),
  );
  await tester.pumpAndSettle();
}

/// Scrolls the current page until [target] is built and visible.
Future<void> reveal(WidgetTester tester, Finder target) async {
  await tester.scrollUntilVisible(
    target,
    200,
    scrollable: find
        .descendant(
          of: find.byType(ListView).hitTestable().last,
          matching: find.byType(Scrollable),
        )
        .first,
  );
  await tester.pumpAndSettle();
}
