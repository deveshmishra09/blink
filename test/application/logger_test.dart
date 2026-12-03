import 'dart:io';

import 'package:blink/application/logger.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory dir;
  setUp(() async => dir = await Directory.systemTemp.createTemp('blink-log'));
  tearDown(() async => dir.delete(recursive: true));

  test('lines carry a timestamp and level', () {
    final log = RollingLogger(dir, clock: () => DateTime(2026, 12, 3, 10))
      ..info('Break started [type=POPUP]')
      ..warn('w')
      ..error('e');
    expect(log.current.readAsLinesSync(), [
      '2026-12-03T10:00:00.000 [info] Break started [type=POPUP]',
      '2026-12-03T10:00:00.000 [warn] w',
      '2026-12-03T10:00:00.000 [error] e',
    ]);
  });

  test('rotates at the size limit and keeps at most maxFiles files', () {
    final log = RollingLogger(dir, maxBytes: 100, maxFiles: 3);
    for (var i = 0; i < 40; i++) {
      log.info('line $i ${'x' * 20}');
    }
    final files = log.files;
    expect(files, hasLength(3));
    expect(files.first.path, endsWith('blink.log'));
    for (final f in files) {
      expect(f.lengthSync(), lessThanOrEqualTo(100));
    }
    expect(log.current.readAsStringSync(), contains('line 39'));
  });
}
