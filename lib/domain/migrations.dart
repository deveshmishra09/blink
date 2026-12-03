/// Settings migrations ported from BreakTimer `store.ts` (Study Table 5.4).
///
/// They run on raw JSON before validation, so desktop `config.json` files
/// from any BreakTimer version can be imported (PRD FR-SET-9, FR-SET-10).
library;

/// The schema version written by this app.
const int currentSchemaVersion = 2;

typedef _Migration = Map<String, Object?> Function(Map<String, Object?>);

const List<String> _days = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

/// Desktop stored Date objects as ISO strings; their local time of day is
/// what mattered (`date.getHours()`).
DateTime _localDate(Object? value) =>
    DateTime.parse(value! as String).toLocal();

/// v1: boolean day flags plus one from/to pair become per-day range lists.
Map<String, Object?> _v1(Map<String, Object?> settings) {
  if (settings['workingHoursMonday'] is! bool) return settings;
  final from = _localDate(settings['workingHoursFrom']);
  final to = _localDate(settings['workingHoursTo']);
  final range = {
    'fromMinutes': from.hour * 60 + from.minute,
    'toMinutes': to.hour * 60 + to.minute,
  };
  for (final day in _days) {
    final key = 'workingHours$day';
    settings[key] = {
      'enabled': settings[key],
      'ranges': [range],
    };
  }
  settings
    ..remove('workingHoursFrom')
    ..remove('workingHoursTo');
  return settings;
}

/// v2: Date-encoded durations become seconds.
Map<String, Object?> _v2(Map<String, Object?> settings) {
  if (settings['breakFrequency'] == null ||
      settings['breakFrequencySeconds'] != null) {
    return settings;
  }
  int seconds(Object? value) {
    final d = _localDate(value);
    return d.hour * 3600 + d.minute * 60 + d.second;
  }

  const fields = {
    'breakFrequency': 'breakFrequencySeconds',
    'breakLength': 'breakLengthSeconds',
    'postponeLength': 'postponeLengthSeconds',
    'idleResetLength': 'idleResetLengthSeconds',
  };
  for (final MapEntry(key: old, value: renamed) in fields.entries) {
    if (settings[old] != null) {
      settings[renamed] = seconds(settings[old]);
      settings.remove(old);
    }
  }
  return settings;
}

const Map<int, _Migration> _migrations = {1: _v1, 2: _v2};

/// Applies every migration above [fromVersion], in order. A migration that
/// throws stops the chain; the result keeps the last good version and the
/// error is reported through [onError] (E24).
({Map<String, Object?> settings, int version}) migrateSettings(
  Map<String, Object?> settings,
  int fromVersion, {
  void Function(String message)? onError,
}) {
  var result = Map<String, Object?>.of(settings);
  var version = fromVersion;
  for (final MapEntry(key: target, value: migrate) in _migrations.entries) {
    if (target <= version) continue;
    try {
      result = migrate(Map<String, Object?>.of(result));
      version = target;
    } on Object catch (error) {
      onError?.call('Failed to apply migration version $target: $error');
      break;
    }
  }
  return (settings: result, version: version);
}
