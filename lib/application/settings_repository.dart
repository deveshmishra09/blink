import 'dart:io';

import '../domain/migrations.dart';
import '../domain/settings.dart';
import 'atomic_file.dart';
import 'logger.dart';

/// What `settings.json` holds (PRD FR-SET-2), mirroring BreakTimer's
/// electron-store keys.
final class StoredSettings {
  const StoredSettings({
    required this.settings,
    this.appInitialized = false,
    this.disableEndTime,
  });

  final Settings settings;
  final bool appInitialized;

  /// Persisted so a timed disable survives a reboot (E17).
  final DateTime? disableEndTime;
}

/// Single writer of `settings.json`: load, migrate, validate, save.
final class SettingsRepository {
  SettingsRepository(this.file, this.log);

  final File file;
  final RollingLogger log;

  /// Loads the file, or defaults when it does not exist yet. A file that
  /// cannot be parsed is kept aside as `settings.json.corrupt` and defaults
  /// are used; both cases are logged.
  Future<StoredSettings> load() async {
    final Map<String, Object?>? json;
    try {
      json = await readJsonObject(file);
    } on FormatException catch (e) {
      final aside = '${file.path}.corrupt';
      log.error(
        'Unreadable settings file, moved to $aside, using defaults: $e',
      );
      await file.rename(aside);
      return const StoredSettings(settings: Settings.defaults);
    }
    if (json == null) {
      log.info('No settings file, using defaults');
      return const StoredSettings(settings: Settings.defaults);
    }
    return decode(json);
  }

  /// Decodes this app's envelope, a desktop `config.json` (`settingsVersion`
  /// instead of `schemaVersion`) or a bare desktop `settings` object, which
  /// has no version and so runs through every migration (PRD FR-SET-9).
  StoredSettings decode(Map<String, Object?> json) {
    final versionField = json['schemaVersion'] ?? json['settingsVersion'];
    final envelope = versionField != null || json.containsKey('settings');
    final version = versionField is int ? versionField : 0;
    final raw = envelope
        ? switch (json['settings']) {
            final Map<String, Object?> s => s,
            _ => <String, Object?>{},
          }
        : json;
    final migrated = migrateSettings(raw, version, onError: log.error);
    if (migrated.version != version) {
      log.info('Migrations completed. New version: ${migrated.version}');
    }
    final settings = Settings.fromJson(migrated.settings, onInvalid: log.warn);
    final disableEnd = json['disableEndTime'];
    return StoredSettings(
      settings: settings,
      appInitialized: json['appInitialized'] == true,
      disableEndTime: disableEnd is int
          ? DateTime.fromMillisecondsSinceEpoch(disableEnd)
          : null,
    );
  }

  Map<String, Object?> encode(StoredSettings stored) => {
    'schemaVersion': currentSchemaVersion,
    'settings': stored.settings.toJson(),
    'appInitialized': stored.appInitialized,
    'disableEndTime': stored.disableEndTime?.millisecondsSinceEpoch,
  };

  Future<void> save(StoredSettings stored) async {
    await file.parent.create(recursive: true);
    await writeJsonAtomically(file, encode(stored));
  }
}
