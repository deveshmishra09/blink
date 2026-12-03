/// Text formatting ported from BreakTimer (PRD Table 5.2).
library;

String _pad2(int n) => n.toString().padLeft(2, '0');

/// Tray title format: "<1m", "25m", "1h", "1h5m" (tray.ts formatCompactDuration).
String compactDuration(int seconds) {
  if (seconds < 60) return '<1m';
  final totalMinutes = seconds ~/ 60;
  final hours = totalMinutes ~/ 60;
  final minutes = totalMinutes % 60;
  if (hours > 0) return minutes > 0 ? '${hours}h${minutes}m' : '${hours}h';
  return '${totalMinutes}m';
}

/// Tray menu label; [minutes] is the truncated whole-minute difference.
String nextBreakLabel(int minutes) {
  if (minutes > 1) return 'Next break in $minutes minutes';
  if (minutes == 1) return 'Next break in 1 minute';
  return 'Next break in less than a minute';
}

/// "Disabled for" suffix (tray.ts getDisableTimeRemaining).
String disableRemaining(int remainingMs) {
  final minutes = (remainingMs / 60000).floor();
  final hours = (minutes / 60).floor();
  if (minutes < 1) return '<1m';
  if (hours > 0) return '${hours}h ${minutes % 60}m';
  return '${minutes}m';
}

/// Strip subtitle (break/utils.ts formatTimeSinceLastBreak).
String sinceLastBreak(int seconds) {
  final hours = seconds ~/ 3600;
  final minutes = (seconds % 3600) ~/ 60;
  if (hours > 0) {
    return '${hours}h${minutes > 0 ? ' ${minutes}m' : ''} since last break';
  }
  if (minutes > 0) return '${minutes}m since last break';
  return 'Less than 1m since last break';
}

/// Natural-break notice body, with standard carries at 60 (fix D4).
String awayText(int seconds) {
  final s = seconds < 0 ? 0 : seconds;
  return 'Away for ${_pad2(s ~/ 3600)}:${_pad2((s % 3600) ~/ 60)}:'
      '${_pad2(s % 60)}';
}

/// Break card remaining time "MM:SS" using total minutes (fix D1).
String remaining(int milliseconds) {
  final totalSeconds = milliseconds <= 0 ? 0 : milliseconds ~/ 1000;
  return '${_pad2(totalSeconds ~/ 60)}:${_pad2(totalSeconds % 60)}';
}

/// Notification body: `<br>` becomes a space, other tags removed, trimmed.
String stripHtml(String html) => html
    .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), ' ')
    .replaceAll(RegExp('<[^>]*>'), '')
    .trim();

/// "HH:mm:ss" for log lines (moment format in breaks.ts).
String clockTime(DateTime t) =>
    '${_pad2(t.hour)}:${_pad2(t.minute)}:${_pad2(t.second)}';
