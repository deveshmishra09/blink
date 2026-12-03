import 'dart:io';

/// Rolling file log carrying BreakTimer's context strings (PRD FR-ENG-21).
///
/// Keeps [maxFiles] files of at most [maxBytes] each: `blink.log`,
/// `blink.1.log` (older) up to `blink.<maxFiles-1>.log`.
final class RollingLogger {
  RollingLogger(
    this.directory, {
    this.maxBytes = 1024 * 1024,
    this.maxFiles = 5,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final Directory directory;
  final int maxBytes;
  final int maxFiles;
  final DateTime Function() _clock;

  File get current => File('${directory.path}/blink.log');

  File _numbered(int n) => File('${directory.path}/blink.$n.log');

  /// All log files, newest first (for "Share logs").
  List<File> get files => [
    current,
    for (var i = 1; i < maxFiles; i++) _numbered(i),
  ].where((f) => f.existsSync()).toList();

  void info(String message) => _write('info', message);

  void warn(String message) => _write('warn', message);

  void error(String message) => _write('error', message);

  void _write(String level, String message) {
    directory.createSync(recursive: true);
    final line = '${_clock().toIso8601String()} [$level] $message\n';
    if (current.existsSync() && current.lengthSync() + line.length > maxBytes) {
      _rotate();
    }
    current.writeAsStringSync(line, mode: FileMode.append, flush: true);
  }

  void _rotate() {
    final oldest = _numbered(maxFiles - 1);
    if (oldest.existsSync()) oldest.deleteSync();
    for (var i = maxFiles - 2; i >= 1; i--) {
      final f = _numbered(i);
      if (f.existsSync()) f.renameSync(_numbered(i + 1).path);
    }
    current.renameSync(_numbered(1).path);
  }
}
