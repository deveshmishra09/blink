import 'dart:convert';
import 'dart:io';

import 'package:blink/application/engine_commands.dart';
import 'package:blink/application/engine_driver.dart';
import 'package:blink/application/logger.dart';
import 'package:blink/application/runtime_snapshot.dart';
import 'package:blink/application/settings_repository.dart';
import 'package:blink/domain/engine_io.dart';
import 'package:blink/domain/settings.dart';
import 'package:blink/domain/status.dart';
import 'package:blink/domain/widget_model.dart';
import 'package:flutter_test/flutter_test.dart';

final class _Platform implements EnginePlatform {
  final List<Effect> effects = [];

  @override
  Future<void> perform(Effect effect) async => effects.add(effect);

  @override
  Future<void> updateStatus(Status status, WidgetModel widget) async {}
}

void main() {
  late Directory dir;
  late EngineDriver driver;
  late EngineCommands commands;
  late _Platform platform;
  var quitCalled = false;
  final now = DateTime(2026, 8, 24, 9);

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('blink-cmd');
    final log = RollingLogger(Directory('${dir.path}/logs'));
    platform = _Platform();
    driver = EngineDriver(
      settingsRepository: SettingsRepository(
        File('${dir.path}/settings.json'),
        log,
      ),
      runtimeStore: RuntimeSnapshotStore(File('${dir.path}/runtime.json'), log),
      platform: platform,
      log: log,
      bootCount: 1,
      clock: () => now,
    );
    quitCalled = false;
    commands = EngineCommands(driver, onQuit: () async => quitCalled = true);
    await driver.start(interactive: false);
  });
  tearDown(() async => dir.delete(recursive: true));

  test('settings round-trip through JSON with validation (E22)', () async {
    await commands.saveSettingsJson(
      jsonEncode({
        ...Settings.defaults.toJson(),
        'breakTitle': 'Look away',
        'breakLengthSeconds': -1,
      }),
    );
    final saved = Settings.fromJson(
      jsonDecode(commands.settingsJson()) as Map<String, Object?>,
    );
    expect(saved.breakTitle, 'Look away');
    expect(saved.breakLengthSeconds, 20);
    expect(
      driver.log.current.readAsStringSync(),
      contains('breakLengthSeconds'),
    );
  });

  test('app initialized flag', () async {
    expect(commands.appInitialized, isFalse);
    await commands.setAppInitialized();
    expect(commands.appInitialized, isTrue);
  });

  test('status is available after start', () async {
    final status = await commands.status();
    expect(status.breaksEnabled, isTrue);
  });

  test('control actions map to engine inputs', () async {
    await commands.control(ControlAction.disable, minutes: 60);
    expect(driver.state.disableEndTime, now.add(const Duration(hours: 1)));
    await commands.control(ControlAction.enable);
    expect(driver.settings.breaksEnabled, isTrue);
    await commands.control(ControlAction.restOfDay);
    expect(driver.settings.breaksEnabled, isFalse);
    await commands.control(ControlAction.disable);
    expect(driver.state.disableEndTime, isNull);
    await commands.control(ControlAction.enable);
    await commands.control(ControlAction.startBreakNow);
    expect(driver.state.havingBreak, isTrue);
    expect(platform.effects.whereType<ShowBreak>(), isNotEmpty);
  });

  test('overlay buttons map to engine inputs', () async {
    await commands.startBreakNow();
    await commands.overlayButton(OverlayButton.start);
    expect(platform.effects.whereType<ShowBreak>(), isNotEmpty);
    await commands.overlayButton(OverlayButton.end);
    expect(driver.state.havingBreak, isFalse);
    await commands.startBreakNow();
    await commands.overlayClosedExternally();
    expect(driver.state.havingBreak, isFalse);
    await commands.overlayButton(OverlayButton.snooze);
    await commands.overlayButton(OverlayButton.skip);
  });

  test('fallback notification actions reach their engine inputs', () async {
    // No strip is up, so each input reports itself as ignored.
    await commands.control(ControlAction.start);
    await commands.control(ControlAction.snooze);
    await commands.control(ControlAction.skip);
    final log = driver.log.current.readAsStringSync();
    expect(log, contains('Start ignored [no strip]'));
    expect(log, contains('Snooze ignored [not available]'));
    expect(log, contains('Skip ignored [not available]'));
  });

  test('ControlAction wire values', () {
    expect(ControlAction.fromWire('REST_OF_DAY'), ControlAction.restOfDay);
    expect(ControlAction.fromWire('NOPE'), isNull);
  });

  test('imports a desktop config.json (FR-SET-9)', () async {
    final result = await commands.importSettingsJson(
      jsonEncode({
        'settingsVersion': 2,
        'settings': {'breakFrequencySeconds': 900, 'soundType': 'PING'},
        'appInitialized': true,
      }),
    );
    final s = Settings.fromJson(jsonDecode(result) as Map<String, Object?>);
    expect(s.breakFrequencySeconds, 900);
    // Ping is no longer shipped: it plays Blip.
    expect(s.soundType, SoundType.blip);
    await expectLater(
      commands.importSettingsJson('[1]'),
      throwsFormatException,
    );
  });

  test('export carries the schema envelope', () {
    final json =
        jsonDecode(commands.exportSettingsJson()) as Map<String, Object?>;
    expect(json['schemaVersion'], 2);
    expect(json['settings'], isA<Map<String, Object?>>());
  });

  test('log files and quit', () async {
    expect(commands.logFiles().single, endsWith('blink.log'));
    await commands.control(ControlAction.quit);
    expect(quitCalled, isTrue);
    expect(driver.ticking, isFalse);
  });
}
