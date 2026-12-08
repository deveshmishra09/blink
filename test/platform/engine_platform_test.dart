import 'dart:convert';
import 'dart:io';

import 'package:blink/application/engine_commands.dart';
import 'package:blink/application/engine_driver.dart';
import 'package:blink/application/logger.dart';
import 'package:blink/application/runtime_snapshot.dart';
import 'package:blink/application/settings_repository.dart';
import 'package:blink/domain/break_state.dart';
import 'package:blink/domain/engine_io.dart';
import 'package:blink/domain/idle_state.dart';
import 'package:blink/domain/settings.dart';
import 'package:blink/domain/status.dart';
import 'package:blink/domain/widget_model.dart';
import 'package:blink/platform/engine_platform.dart';
import 'package:blink/platform/pigeon/messages.g.dart' as p;
import 'package:flutter_test/flutter_test.dart';

final class _Host extends p.PlatformEffects {
  final List<String> calls = [];

  @override
  Future<void> showOverlay(p.OverlayCommand command) async =>
      calls.add('show ${command.kind.name} ${command.fullScreen}');

  @override
  Future<void> hideOverlay() async => calls.add('hide');

  @override
  Future<void> closeOverlay() async => calls.add('close');

  @override
  Future<void> playSound(
    String soundType,
    bool isStart,
    double volume,
    bool silencedAllowed,
  ) async => calls.add('sound $soundType $isStart $volume $silencedAllowed');

  @override
  Future<void> showBreakNotification(String title, String body) async =>
      calls.add('break $title');

  @override
  Future<void> showIdleNotification(String body) async =>
      calls.add('idle $body');

  @override
  Future<void> setAutoLaunch(bool enabled) async => calls.add('auto $enabled');

  @override
  Future<void> updateStatus(p.StatusMessage status) async =>
      calls.add('status ${status.headline}');

  @override
  Future<void> stopService() async => calls.add('stop');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final now = DateTime(2026, 8, 24, 9);
  final session = BreakSession(
    phase: BreakPhase.strip,
    phaseStartedAt: now,
    startedFromTray: false,
    showSnooze: true,
    showSkip: false,
    timeSinceLastBreakSeconds: 0,
  );

  test('every effect reaches the host', () async {
    final host = _Host();
    final platform = PigeonEnginePlatform(host)
      ..settings = () =>
          Settings.defaults.copyWith(playSoundsWhenSilenced: true);
    for (final e in <Effect>[
      ShowStrip(session),
      ShowBreak(session.copyWith(phase: BreakPhase.breaking), fullScreen: true),
      const HideOverlay(),
      const CloseOverlay(),
      const PlaySound(SoundType.gong, SoundCue.end, 0.5),
      const ShowBreakNotification('Time for a break!', 'b'),
      const ShowIdleNotification('Away for 00:05:00'),
      const SetAutoLaunch(false),
      const PersistSettings(Settings.defaults),
      const LogLine('x'),
    ]) {
      await platform.perform(e);
    }
    const status = Status(
      lines: ['Next break in 5 minutes'],
      headline: 'Next break in 5 minutes',
      compactText: '5m',
      breaksEnabled: true,
      havingBreak: false,
      canStartBreakNow: true,
    );
    await platform.updateStatus(
      status,
      widgetModelOf(status, Settings.defaults, DateTime(2026, 12, 8, 10)),
    );
    expect(host.calls, [
      'show strip false',
      'show breaking true',
      'hide',
      'close',
      'sound GONG false 0.5 true',
      'break Time for a break!',
      'idle Away for 00:05:00',
      'auto false',
      'status Next break in 5 minutes',
    ]);
  });

  test('overlay command and status message carry JSON', () {
    final c = overlayCommand(session, Settings.defaults, fullScreen: false);
    expect(
      BreakSession.fromJson(jsonDecode(c.sessionJson) as Map<String, Object?>),
      session,
    );
    const status = Status(
      lines: ['Idle'],
      headline: 'Idle',
      compactText: null,
      breaksEnabled: true,
      havingBreak: false,
      canStartBreakNow: true,
    );
    final m = statusMessage(status);
    expect(
      Status.fromJson(jsonDecode(m.statusJson) as Map<String, Object?>),
      status,
    );
  });

  test('keyguard maps to IdleState (Table 4.3)', () {
    expect(
      idleOf(p.DeviceState(interactive: true, locked: true, inCall: false)),
      IdleState.locked,
    );
    expect(
      idleOf(p.DeviceState(interactive: true, locked: false, inCall: false)),
      IdleState.active,
    );
  });

  group('handlers', () {
    late Directory dir;
    late EngineDriver driver;
    late _Host host;
    late PigeonCommandHandler handler;
    late PigeonSignalHandler signals;

    setUp(() async {
      dir = await Directory.systemTemp.createTemp('blink-pigeon');
      final log = RollingLogger(Directory('${dir.path}/logs'));
      host = _Host();
      final platform = PigeonEnginePlatform(host);
      driver = EngineDriver(
        settingsRepository: SettingsRepository(File('${dir.path}/s.json'), log),
        runtimeStore: RuntimeSnapshotStore(File('${dir.path}/r.json'), log),
        platform: platform,
        log: log,
        bootCount: 1,
        clock: () => now,
      );
      platform.settings = () => driver.settings;
      final commands = EngineCommands(driver, onQuit: host.stopService);
      handler = PigeonCommandHandler(commands, host);
      signals = PigeonSignalHandler(driver, commands);
      await driver.start(interactive: false);
    });
    tearDown(() async => dir.delete(recursive: true));

    test('commands', () async {
      final json = await handler.getSettingsJson();
      await handler.saveSettingsJson(json);
      expect(await handler.getAppInitialized(), isFalse);
      await handler.setAppInitialized();
      expect((await handler.getStatus()).breaksEnabled, isTrue);
      await handler.disableBreaks(30);
      await handler.enableBreaks();
      await handler.disableRestOfDay();
      await handler.enableBreaks();
      await handler.startBreakNow();
      await handler.overlayAction(p.OverlayAction.start);
      await handler.overlayAction(p.OverlayAction.end);
      await handler.overlayAction(p.OverlayAction.snooze);
      await handler.overlayAction(p.OverlayAction.skip);
      await handler.previewSound('PING', 0.3);
      expect(host.calls, contains('sound PING true 0.3 true'));
      expect(await handler.importSettingsJson(json), isNotEmpty);
      expect(await handler.exportSettingsJson(), contains('schemaVersion'));
      expect(await handler.logFiles(), isNotEmpty);
      await handler.quit();
      expect(host.calls.last, 'stop');
    });

    test('signals', () async {
      await signals.onDeviceState(
        p.DeviceState(interactive: true, locked: false, inCall: false),
      );
      expect(driver.ticking, isTrue);
      await signals.onControlAction('DISABLE', 60);
      expect(driver.settings.breaksEnabled, isFalse);
      await signals.onControlAction('BOGUS', null);
      expect(
        driver.log.current.readAsStringSync(),
        contains('Unknown control action BOGUS'),
      );
      await signals.onControlAction('ENABLE', null);
      await signals.onControlAction('START_BREAK_NOW', null);
      await signals.onOverlayClosedExternally();
      expect(driver.state.havingBreak, isFalse);
      await driver.stop();
    });
  });
}
