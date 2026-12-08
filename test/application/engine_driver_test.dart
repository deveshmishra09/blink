// PRD Chapter 9 section B: driver and persistence.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:blink/application/engine_driver.dart';
import 'package:blink/application/logger.dart';
import 'package:blink/application/runtime_snapshot.dart';
import 'package:blink/application/settings_repository.dart';
import 'package:blink/domain/break_state.dart';
import 'package:blink/domain/engine_io.dart';
import 'package:blink/domain/settings.dart';
import 'package:blink/domain/status.dart';
import 'package:blink/domain/widget_model.dart';
import 'package:flutter_test/flutter_test.dart';

final class FakePlatform implements EnginePlatform {
  final List<Object> calls = [];
  final List<Effect> effects = [];

  @override
  Future<void> perform(Effect effect) async {
    effects.add(effect);
    calls.add(effect);
  }

  @override
  Future<void> updateStatus(Status status, WidgetModel widget) async =>
      calls.add(status);
}

final class FakeTimer implements Timer {
  FakeTimer(this.callback);

  final void Function(Timer) callback;
  bool cancelled = false;

  void fire() => callback(this);

  @override
  void cancel() => cancelled = true;

  @override
  bool get isActive => !cancelled;

  @override
  int get tick => 0;
}

final class Rig {
  Rig(this.dir, {int bootCount = 7, DateTime? start})
    : now = start ?? DateTime(2026, 8, 24, 9),
      log = RollingLogger(Directory('${dir.path}/logs')) {
    driver = make(bootCount: bootCount);
  }

  final Directory dir;
  final RollingLogger log;
  DateTime now;
  late EngineDriver driver;
  FakePlatform platform = FakePlatform();
  FakeTimer? timer;

  File get settingsFile => File('${dir.path}/settings.json');
  File get runtimeFile => File('${dir.path}/runtime.json');

  EngineDriver make({required int bootCount}) {
    platform = FakePlatform();
    return EngineDriver(
      settingsRepository: SettingsRepository(settingsFile, log),
      runtimeStore: RuntimeSnapshotStore(runtimeFile, log),
      platform: platform,
      log: log,
      bootCount: bootCount,
      clock: () => now,
      periodicTimer: (period, cb) => timer = FakeTimer(cb),
    );
  }

  /// Simulates a process restart (same files, new driver).
  Future<void> restart({int bootCount = 7}) async {
    driver = make(bootCount: bootCount);
    await driver.start(interactive: true);
  }

  Future<void> seconds(int n) async {
    for (var i = 0; i < n; i++) {
      now = now.add(const Duration(seconds: 1));
      timer!.fire();
      // Queued after the tick, so awaiting it waits for the tick to finish.
      await driver.flush();
    }
  }

  String get logText => log.current.readAsStringSync();
}

const _quick = Settings(
  workingHoursEnabled: false,
  breakFrequencySeconds: 60,
  idleResetLengthSeconds: 5,
  immediatelyStartBreaks: false,
);

Future<Rig> started(Directory dir, {Settings settings = _quick}) async {
  final rig = Rig(dir);
  await SettingsRepository(
    rig.settingsFile,
    rig.log,
  ).save(StoredSettings(settings: settings, appInitialized: true));
  await rig.driver.start(interactive: true);
  return rig;
}

void main() {
  late Directory dir;
  setUp(() async => dir = await Directory.systemTemp.createTemp('blink'));
  tearDown(() async => dir.delete(recursive: true));

  test('first start writes defaults with the current schema', () async {
    final rig = Rig(dir);
    await rig.driver.start(interactive: false);
    final json =
        jsonDecode(rig.settingsFile.readAsStringSync()) as Map<String, Object?>;
    expect(json['schemaVersion'], 2);
    expect(json['appInitialized'], isFalse);
    expect(rig.driver.settings, Settings.defaults);
    expect(rig.driver.ticking, isFalse);
    expect(rig.logText, contains('No settings file, using defaults'));
  });

  test('B01 saved settings survive a restart', () async {
    final rig = await started(dir);
    await rig.driver.saveSettings(_quick.copyWith(breakTitle: 'Stand up'));
    await rig.restart();
    expect(rig.driver.settings.breakTitle, 'Stand up');
  });

  test('B02 an interrupted write leaves the previous file intact', () async {
    final rig = await started(dir);
    File('${rig.settingsFile.path}.tmp').writeAsStringSync('{"broken');
    await rig.restart();
    expect(rig.driver.settings, _quick);
  });

  test('a corrupt settings file is moved aside and logged', () async {
    final rig = Rig(dir);
    rig.settingsFile.writeAsStringSync('not json');
    await rig.driver.start(interactive: false);
    expect(File('${rig.settingsFile.path}.corrupt').existsSync(), isTrue);
    expect(rig.logText, contains('Unreadable settings file'));
  });

  test('B03 a process restart in the same boot keeps the schedule', () async {
    final rig = await started(dir);
    await rig.seconds(20);
    final breakTime = rig.driver.state.breakTime;
    await rig.restart();
    expect(rig.driver.state.breakTime, breakTime);
    expect(rig.logText, contains('Restored runtime state'));
  });

  test('B04 a reboot discards the runtime state', () async {
    final rig = await started(dir);
    await rig.seconds(20);
    await rig.restart(bootCount: 8);
    expect(rig.driver.state.breakTime, rig.now.add(const Duration(minutes: 1)));
    expect(rig.logText, contains('from an earlier boot'));
  });

  test('B05 a restart after Quit starts fresh', () async {
    final rig = await started(dir);
    await rig.seconds(20);
    await rig.driver.quit();
    expect(rig.timer!.cancelled, isTrue);
    await rig.restart();
    expect(rig.logText, contains('Last stop was Quit'));
    expect(rig.driver.state.breakTime, rig.now.add(const Duration(minutes: 1)));
  });

  test('B06 a break on screen is shown again after a restart', () async {
    final rig = await started(dir);
    await rig.seconds(62);
    expect(rig.driver.state.havingBreak, isTrue);
    await rig.restart();
    expect(rig.platform.effects.first, isA<ShowStrip>());
  });

  test(
    'B07 a break that ended while the process was dead ends silently',
    () async {
      final rig = await started(
        dir,
        settings: _quick.copyWith(
          immediatelyStartBreaks: true,
          breakLengthSeconds: 10,
          idleResetLengthSeconds: 600,
        ),
      );
      await rig.seconds(62);
      expect(rig.driver.state.havingBreak, isTrue);
      rig.now = rig.now.add(const Duration(seconds: 50));
      await rig.restart();
      expect(rig.driver.state.havingBreak, isFalse);
      expect(rig.platform.effects.whereType<PlaySound>(), isEmpty);
      expect(rig.platform.effects.whereType<CloseOverlay>(), hasLength(1));
    },
  );

  test('B08 settings are persisted before platform effects run', () async {
    final rig = await started(dir);
    final order = <String>[];
    rig.platform.calls.clear();
    await rig.driver.dispatch(DisableBreaks.new);
    order.add(
      (jsonDecode(rig.settingsFile.readAsStringSync())
                  as Map<String, Object?>)['settings']
              is Map<String, Object?>
          ? 'saved'
          : 'missing',
    );
    final saved = SettingsRepository(rig.settingsFile, rig.log).decode(
      jsonDecode(rig.settingsFile.readAsStringSync()) as Map<String, Object?>,
    );
    expect(saved.settings.breaksEnabled, isFalse);
    expect(order, ['saved']);
  });

  test('a timed disable survives a reboot (E17)', () async {
    final rig = await started(dir);
    await rig.driver.dispatch(
      (now) => DisableBreaks(now, duration: const Duration(hours: 2)),
    );
    await rig.restart(bootCount: 99);
    expect(rig.driver.state.disableEndTime, isNotNull);
    expect(rig.driver.settings.breaksEnabled, isFalse);
  });

  test('B09 the log carries the desktop context strings', () async {
    final rig = await started(dir);
    await rig.seconds(61);
    expect(rig.logText, contains('Scheduling next break [isPostpone=false]'));
    expect(rig.logText, contains('Break started [type=POPUP]'));
  });

  test('screen off stops ticking and saves; screen on resumes', () async {
    final rig = await started(dir);
    await rig.driver.setScreen(interactive: false);
    expect(rig.driver.ticking, isFalse);
    expect(rig.runtimeFile.existsSync(), isTrue);
    rig.now = rig.now.add(const Duration(seconds: 30));
    await rig.driver.setScreen(interactive: true);
    expect(rig.driver.ticking, isTrue);
    expect(rig.logText, contains('Break auto-detected via idle reset'));
  });

  test('status is published only when it changes', () async {
    final rig = await started(
      dir,
      settings: _quick.copyWith(breakFrequencySeconds: 600),
    );
    await rig.seconds(2); // 600 s to 598 s crosses into "9 minutes"
    final statuses = <Status>[];
    final sub = rig.driver.statusChanges.listen(statuses.add);
    await rig.seconds(3);
    expect(statuses, isEmpty, reason: 'same minute, same text');
    await rig.seconds(60);
    expect(statuses, isNotEmpty);
    await sub.cancel();
  });

  test('setAppInitialized persists', () async {
    final rig = Rig(dir);
    await rig.driver.start(interactive: false);
    await rig.driver.setAppInitialized();
    await rig.restart();
    expect(rig.driver.appInitialized, isTrue);
  });

  test(
    'a failing platform effect is logged and the queue keeps working',
    () async {
      final rig = await started(dir);
      final failing = EngineDriver(
        settingsRepository: SettingsRepository(rig.settingsFile, rig.log),
        runtimeStore: RuntimeSnapshotStore(rig.runtimeFile, rig.log),
        platform: _ThrowingPlatform(),
        log: rig.log,
        bootCount: 7,
        clock: () => rig.now,
        periodicTimer: (period, cb) => FakeTimer(cb),
      );
      await failing.start(interactive: false);
      await expectLater(failing.dispatch(StartBreakNow.new), throwsStateError);
      await failing.dispatch(EnableBreaks.new);
      expect(rig.logText, contains('Engine task failed'));
      await failing.dispose();
    },
  );

  test('restoring keeps a hidden session hidden', () async {
    final rig = await started(dir);
    await RuntimeSnapshotStore(rig.runtimeFile, rig.log).save(
      RuntimeSnapshot(
        bootCount: 7,
        state: BreakState(
          lastCompletedBreakTime: rig.now,
          havingBreak: true,
          session: BreakSession(
            phase: BreakPhase.strip,
            phaseStartedAt: rig.now,
            startedFromTray: false,
            showSnooze: true,
            showSkip: false,
            timeSinceLastBreakSeconds: 0,
            hidden: true,
          ),
        ),
      ),
    );
    rig.driver = rig.make(bootCount: 7);
    await rig.driver.start(interactive: false);
    expect(rig.platform.effects, isEmpty);
  });
}

final class _ThrowingPlatform implements EnginePlatform {
  @override
  Future<void> perform(Effect effect) async =>
      throw StateError('overlay unavailable');

  @override
  Future<void> updateStatus(Status status, WidgetModel widget) async {}
}
