import 'dart:convert';
import 'dart:io';

/// Writes [json] to [file] atomically: a temporary file, then a rename, so
/// a crash mid-write leaves the previous content intact (PRD FR-BG-14).
Future<void> writeJsonAtomically(File file, Object? json) async {
  final temp = File('${file.path}.tmp');
  await temp.writeAsString(jsonEncode(json), flush: true);
  await temp.rename(file.path);
}

/// Reads a JSON object from [file]; null if the file does not exist.
/// Throws [FormatException] if the content is not a JSON object.
Future<Map<String, Object?>?> readJsonObject(File file) async {
  if (!file.existsSync()) return null;
  final decoded = jsonDecode(await file.readAsString());
  if (decoded is! Map<String, Object?>) {
    throw FormatException('Expected a JSON object in ${file.path}');
  }
  return decoded;
}
