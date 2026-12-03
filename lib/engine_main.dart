import 'dart:io';

import 'package:flutter/widgets.dart';

import 'application/engine_commands.dart';
import 'application/engine_driver.dart';
import 'application/logger.dart';
import 'application/runtime_snapshot.dart';
import 'application/settings_repository.dart';
import 'platform/engine_platform.dart';
import 'platform/pigeon/messages.g.dart' as p;

/// Entrypoint of the headless engine run by BreakService (PRD 3.3).
///
/// Owns the only [EngineDriver]; every UI engine reaches it through the
/// Kotlin hub.
@pragma('vm:entry-point')
Future<void> engineMain() async {
  WidgetsFlutterBinding.ensureInitialized();
  final host = p.PlatformEffects();
  final dir = await host.filesDir();
  final log = RollingLogger(Directory('$dir/logs'));
  final platform = PigeonEnginePlatform(host);
  final driver = EngineDriver(
    settingsRepository: SettingsRepository(File('$dir/settings.json'), log),
    runtimeStore: RuntimeSnapshotStore(File('$dir/runtime.json'), log),
    platform: platform,
    log: log,
    bootCount: await host.bootCount(),
  );
  platform.settings = () => driver.settings;
  final commands = EngineCommands(driver, onQuit: host.stopService);

  final device = await host.deviceState();
  log.info('Engine starting');
  await driver.start(
    interactive: device.interactive,
    idle: idleOf(device),
    inCall: device.inCall,
  );
  p.EngineCommandHandler.setUp(PigeonCommandHandler(commands, host));
  p.PlatformSignals.setUp(PigeonSignalHandler(driver, commands));
  await host.engineReady();
}
