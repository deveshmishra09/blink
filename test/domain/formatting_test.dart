import 'package:blink/domain/formatting.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('A46 compactDuration boundaries 59, 60, 3599, 3600, 3660 s', () {
    expect(compactDuration(59), '<1m');
    expect(compactDuration(60), '1m');
    expect(compactDuration(3599), '59m');
    expect(compactDuration(3600), '1h');
    expect(compactDuration(3660), '1h1m');
  });

  test('nextBreakLabel', () {
    expect(nextBreakLabel(25), 'Next break in 25 minutes');
    expect(nextBreakLabel(1), 'Next break in 1 minute');
    expect(nextBreakLabel(0), 'Next break in less than a minute');
  });

  test('disableRemaining', () {
    expect(disableRemaining(59999), '<1m');
    expect(disableRemaining(45 * 60000), '45m');
    expect(disableRemaining(80 * 60000), '1h 20m');
  });

  test('sinceLastBreak', () {
    expect(sinceLastBreak(59), 'Less than 1m since last break');
    expect(sinceLastBreak(600), '10m since last break');
    expect(sinceLastBreak(3600), '1h since last break');
    expect(sinceLastBreak(3660), '1h 1m since last break');
  });

  test('awayText carries at 60 (fix D4)', () {
    expect(awayText(60), 'Away for 00:01:00');
    expect(awayText(3600), 'Away for 01:00:00');
    expect(awayText(3661), 'Away for 01:01:01');
  });

  test('remaining uses total minutes (fix D1)', () {
    expect(remaining(90 * 60 * 1000), '90:00');
    expect(remaining(65 * 1000 + 999), '01:05');
    expect(remaining(-5), '00:00');
  });

  test('stripHtml', () {
    expect(stripHtml(' a<br/>b<BR>c <i>d</i> '), 'a b c d');
  });
}
