import 'package:blink/domain/migrations.dart';
import 'package:blink/domain/settings.dart';
import 'package:flutter_test/flutter_test.dart';

String _iso(int h, int m, [int s = 0]) =>
    DateTime(2020, 1, 1, h, m, s).toUtc().toIso8601String();

void main() {
  test('A47 a pre-v1 desktop file migrates to the current schema', () {
    final legacy = <String, Object?>{
      'workingHoursMonday': true,
      'workingHoursTuesday': true,
      'workingHoursWednesday': false,
      'workingHoursThursday': true,
      'workingHoursFriday': true,
      'workingHoursSaturday': false,
      'workingHoursSunday': false,
      'workingHoursFrom': _iso(8, 30),
      'workingHoursTo': _iso(17, 15),
      'breakFrequency': _iso(0, 45),
      'breakLength': _iso(0, 5, 30),
      'postponeLength': _iso(0, 10),
      'idleResetLength': _iso(0, 7),
    };
    final r = migrateSettings(legacy, 0);
    expect(r.version, currentSchemaVersion);
    final s = Settings.fromJson(r.settings);
    expect(s.breakFrequencySeconds, 45 * 60);
    expect(s.breakLengthSeconds, 330);
    expect(s.postponeLengthSeconds, 600);
    expect(s.idleResetLengthSeconds, 420);
    expect(s.hoursFor(Weekday.wednesday).enabled, isFalse);
    expect(
      s.hoursFor(Weekday.monday).ranges.single,
      const WorkingHoursRange(fromMinutes: 510, toMinutes: 1035),
    );
    expect(r.settings.containsKey('workingHoursFrom'), isFalse);
    expect(r.settings.containsKey('breakFrequency'), isFalse);
  });

  test('current settings pass through unchanged', () {
    final json = Settings.defaults.toJson();
    final r = migrateSettings(json, 0);
    expect(r.version, 2);
    expect(Settings.fromJson(r.settings), Settings.defaults);
  });

  test('migrations at or below the stored version are skipped', () {
    final r = migrateSettings({'workingHoursMonday': true}, 2);
    expect(r.settings['workingHoursMonday'], isTrue);
  });

  test('E24 a failing migration stops the chain and reports', () {
    final errors = <String>[];
    final r = migrateSettings(
      {'workingHoursMonday': true, 'workingHoursFrom': 'not a date'},
      0,
      onError: errors.add,
    );
    expect(r.version, 0);
    expect(errors.single, startsWith('Failed to apply migration version 1'));
  });
}
