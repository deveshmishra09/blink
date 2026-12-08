import 'dart:io';

import 'package:blink/application/logger.dart';
import 'package:blink/application/settings_repository.dart';
import 'package:blink/domain/settings.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory dir;
  late SettingsRepository repo;
  setUp(() async {
    dir = await Directory.systemTemp.createTemp('blink-repo');
    final log = RollingLogger(Directory('${dir.path}/logs'));
    repo = SettingsRepository(File('${dir.path}/settings.json'), log);
  });
  tearDown(() async => dir.delete(recursive: true));

  test('FR-SET-9 a bare settings object imports like an envelope', () {
    final stored = repo.decode({
      'breakFrequencySeconds': 900,
      'soundType': 'PING',
    });
    expect(stored.settings.breakFrequencySeconds, 900);
    // Ping is no longer shipped: it plays Blip.
    expect(stored.settings.soundType, SoundType.blip);
  });

  test('a bare pre-v1 settings object is migrated', () {
    final stored = repo.decode({
      'breakFrequency': DateTime(2020, 1, 1, 0, 45).toUtc().toIso8601String(),
    });
    expect(stored.settings.breakFrequencySeconds, 45 * 60);
  });

  test('an envelope keeps appInitialized and the disable timer', () {
    final stored = repo.decode({
      'schemaVersion': 2,
      'settings': {'breaksEnabled': false},
      'appInitialized': true,
      'disableEndTime': 1000,
    });
    expect(stored.settings.breaksEnabled, isFalse);
    expect(stored.appInitialized, isTrue);
    expect(stored.disableEndTime, DateTime.fromMillisecondsSinceEpoch(1000));
  });
}
