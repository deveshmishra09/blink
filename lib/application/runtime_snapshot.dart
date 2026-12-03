import 'dart:io';

import '../domain/break_state.dart';
import 'atomic_file.dart';
import 'logger.dart';

/// `runtime.json`: scheduler state that survives a process restart within
/// one boot session (PRD FR-BG-13 to FR-BG-15, deviation G5).
final class RuntimeSnapshot {
  const RuntimeSnapshot({
    required this.bootCount,
    required this.state,
    this.lastStopWasQuit = false,
  });

  final int bootCount;
  final BreakState state;
  final bool lastStopWasQuit;
}

final class RuntimeSnapshotStore {
  RuntimeSnapshotStore(this.file, this.log);

  final File file;
  final RollingLogger log;

  Future<void> save(RuntimeSnapshot snapshot) async {
    await file.parent.create(recursive: true);
    await writeJsonAtomically(file, {
      'bootCount': snapshot.bootCount,
      'lastStopWasQuit': snapshot.lastStopWasQuit,
      'state': snapshot.state.toJson(),
    });
  }

  /// The saved state if it belongs to [bootCount] and the app was not quit;
  /// otherwise null, with the reason logged.
  Future<BreakState?> restore(int bootCount) async {
    final Map<String, Object?>? json;
    try {
      json = await readJsonObject(file);
    } on FormatException catch (e) {
      log.error('Unreadable runtime snapshot, starting fresh: $e');
      return null;
    }
    if (json == null) return null;
    if (json['bootCount'] != bootCount) {
      log.info('Runtime snapshot from an earlier boot, starting fresh');
      return null;
    }
    if (json['lastStopWasQuit'] == true) {
      log.info('Last stop was Quit, starting fresh');
      return null;
    }
    try {
      return BreakState.fromJson(json['state']! as Map<String, Object?>);
    } on Object catch (e) {
      log.error('Invalid runtime snapshot, starting fresh: $e');
      return null;
    }
  }
}
