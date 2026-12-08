import 'dart:convert';

import 'package:blink/domain/settings.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('defaults match BreakTimer defaultSettings, phone timings aside', () {
    const s = Settings.defaults;
    // A break every 20 minutes for 20 seconds (the desktop's are 28 and 2
    // minutes): the 20-20-20 eye rule, short enough to keep.
    expect(s.breakFrequencySeconds, 1200);
    expect(s.breakLengthSeconds, 20);
    expect(s.postponeLengthSeconds, 180);
    expect(s.postponeLimit, 0);
    expect(s.idleResetLengthSeconds, 120);
    expect(s.notificationType, NotificationType.popup);
    // Blink's default sound is the soft Nudge at 70 % (the desktop's is
    // Gong at full volume).
    expect(s.soundType, SoundType.nudge);
    expect(s.breakSoundVolume, 0.7);
    expect(s.breakTitle, 'Time for a break.');
    expect(
      s.breakMessage,
      'Rest your eyes.\nStretch your legs.\nBreathe. Relax.',
    );
    expect(s.backgroundColor, '#141414');
    expect(s.backdropOpacity, 0.7);
    expect(s.skipBreakEnabled, isFalse);
    expect(s.playSoundsWhenSilenced, isFalse);
    expect(s.highlightColor, HighlightColor.sage);
    // Blink: 09:00 to 21:00 every day, weekends included (the desktop has
    // 09:00 to 18:00, Monday to Friday).
    for (final day in Weekday.values) {
      expect(s.hoursFor(day).enabled, isTrue);
      expect(s.hoursFor(day).ranges.single, defaultWorkingRange);
    }
    expect(defaultWorkingRange.toMinutes, 21 * 60);
  });

  test('JSON uses desktop keys and wire values and round-trips', () {
    final json = Settings.defaults.toJson();
    expect(json['notificationType'], 'POPUP');
    expect(json['trayTextMode'], 'TIME_TO_NEXT_BREAK');
    expect(json['soundType'], 'NUDGE');
    expect(json['workingHoursMonday'], {
      'enabled': true,
      'ranges': [
        {'fromMinutes': 540, 'toMinutes': 1260},
      ],
    });
    final decoded = jsonDecode(jsonEncode(json)) as Map<String, Object?>;
    expect(Settings.fromJson(decoded), Settings.defaults);
  });

  test('missing fields take defaults silently', () {
    final messages = <String>[];
    final s = Settings.fromJson({
      'breakLengthSeconds': 30,
    }, onInvalid: messages.add);
    expect(s, Settings.defaults.copyWith(breakLengthSeconds: 30));
    expect(messages, isEmpty);
  });

  test('A48 invalid fields are replaced by defaults and reported', () {
    final messages = <String>[];
    final s = Settings.fromJson({
      'breakFrequencySeconds': -5,
      'breakLengthSeconds': 86400,
      'postponeLimit': 9,
      'notificationType': 'BANNER',
      'soundType': 3,
      'breakSoundVolume': 1.5,
      'backdropOpacity': 0.1,
      'backgroundColor': 'teal',
      'breakTitle': 'x' * 201,
      'workingHoursMonday': {'enabled': true, 'ranges': <Object>[]},
      'workingHoursTuesday': {
        'enabled': true,
        'ranges': [
          {'fromMinutes': 1000, 'toMinutes': 900},
        ],
      },
      'autoLaunch': 'yes',
    }, onInvalid: messages.add);
    expect(s, Settings.defaults);
    expect(messages, hasLength(12));
  });

  test('highlight colour round-trips and falls back to sage', () {
    final lime = Settings.defaults.copyWith(
      highlightColor: HighlightColor.lime,
    );
    expect(lime.toJson()['highlightColor'], 'LIME');
    expect(Settings.fromJson(lime.toJson()), lime);
    final reported = <String>[];
    final bad = Settings.fromJson({
      'highlightColor': 'PURPLE',
    }, onInvalid: reported.add);
    expect(bad.highlightColor, HighlightColor.sage);
    expect(reported, hasLength(1));
  });

  test('app theme round-trips and falls back to the device theme', () {
    expect(Settings.defaults.appTheme, AppTheme.device);
    final dark = Settings.defaults.copyWith(appTheme: AppTheme.dark);
    expect(dark.toJson()['appTheme'], 'DARK');
    expect(Settings.fromJson(dark.toJson()), dark);
    final reported = <String>[];
    final bad = Settings.fromJson({
      'appTheme': 'SEPIA',
    }, onInvalid: reported.add);
    expect(bad.appTheme, AppTheme.device);
    expect(reported, hasLength(1));
  });

  test('colours are normalised to lower case', () {
    expect(Settings.fromJson({'textColor': '#FFAA00'}).textColor, '#ffaa00');
  });

  test('ranges ending after 23:59 are invalid (fix E27)', () {
    expect(
      const WorkingHoursRange(fromMinutes: 1425, toMinutes: 1455).isValid,
      isFalse,
    );
  });

  test('pauseMediaDuringBreaks defaults on and round-trips', () {
    expect(Settings.defaults.pauseMediaDuringBreaks, isTrue);
    final off = Settings.defaults.copyWith(pauseMediaDuringBreaks: false);
    expect(Settings.fromJson(off.toJson()), off);
    expect(
      Settings.fromJson({'pauseMediaDuringBreaks': 'yes'})
          .pauseMediaDuringBreaks,
      isTrue,
    );
  });
}
