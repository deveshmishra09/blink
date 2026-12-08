/// Settings schema ported from BreakTimer `app/types/settings.ts`.
///
/// Field names, units and enum wire values are identical to the desktop
/// app (PRD 5.1), plus the Android-only `playSoundsWhenSilenced`,
/// `pauseMediaDuringBreaks`, `highlightColor`, `appTheme` and `breakMascot`.
/// Defaults follow the desktop app except where a phone differs: a break
/// every 20 minutes for 20 seconds (the 20-20-20 eye rule, short enough
/// to keep as a habit), the soft Nudge sound at 70 %, a graphite break
/// colour, and breaks that begin at once (no warning strip; Warn before
/// breaks turns it on) with End breaks early on.
library;

enum NotificationType {
  notification('NOTIFICATION'),
  popup('POPUP');

  const NotificationType(this.wire);
  final String wire;
}

enum SoundType {
  none('NONE'),
  nudge('NUDGE'),
  pop('POP'),
  chime('CHIME'),
  blip('BLIP'),
  gong('GONG');

  const SoundType(this.wire);
  final String wire;

  /// Asset file stem: `sounds/<stem>_<start|end>.ogg` for Blip and Gong,
  /// which keep BreakTimer's two cues, or `sounds/<stem>.ogg` for both.
  String get fileStem => wire.toLowerCase();

  /// BreakTimer's Bloop, Ping and Sci-fi are no longer shipped; settings
  /// that name them (imports, older installs) play Blip. Blink's earlier
  /// longer sounds (Sparkle to Drift) were dropped for soft ones and play
  /// Nudge.
  static SoundType? fromWire(Object? wire) => switch (wire) {
    'BLOOP' || 'PING' || 'SCIFI' => SoundType.blip,
    'SPARKLE' ||
    'RIPPLE' ||
    'SWELL' ||
    'CASCADE' ||
    'BREEZE' ||
    'DRIFT' => SoundType.nudge,
    _ => _byWire(SoundType.values, wire, (e) => e.wire),
  };
}

/// The app's single highlight colour (dial, progress, active card). Android
/// only; the design's default is Sage.
enum HighlightColor {
  lime('LIME', 0xFFD4F06B, 0xFF151A05),
  sage('SAGE', 0xFFA9C2A0, 0xFF11200F),
  sand('SAND', 0xFFD9B98A, 0xFF2A1C08),
  teal('TEAL', 0xFF6FDCC2, 0xFF05302A);

  const HighlightColor(this.wire, this.argb, this.onArgb);
  final String wire;

  /// The colour itself, and the near-black text drawn on it.
  final int argb;
  final int onArgb;
}

/// Light or dark app, or the phone's choice.
enum AppTheme {
  device('DEVICE'),
  light('LIGHT'),
  dark('DARK');

  const AppTheme(this.wire);
  final String wire;
}

enum TrayTextMode {
  timeToNextBreak('TIME_TO_NEXT_BREAK'),
  timeSinceLastBreak('TIME_SINCE_LAST_BREAK');

  const TrayTextMode(this.wire);
  final String wire;
}

T? _byWire<T extends Enum>(List<T> values, Object? wire, String Function(T) w) {
  for (final v in values) {
    if (w(v) == wire) return v;
  }
  return null;
}

/// Last minute of the day; a range may not end later (fix E27).
const int lastMinuteOfDay = 23 * 60 + 59;

/// Longest duration a TimeInput can express (23:59:59).
const int maxDurationSeconds = 86399;

final class WorkingHoursRange {
  const WorkingHoursRange({required this.fromMinutes, required this.toMinutes});

  final int fromMinutes;
  final int toMinutes;

  bool get isValid =>
      fromMinutes >= 0 &&
      toMinutes <= lastMinuteOfDay &&
      fromMinutes < toMinutes;

  Map<String, Object?> toJson() => {
    'fromMinutes': fromMinutes,
    'toMinutes': toMinutes,
  };

  @override
  bool operator ==(Object other) =>
      other is WorkingHoursRange &&
      other.fromMinutes == fromMinutes &&
      other.toMinutes == toMinutes;

  @override
  int get hashCode => Object.hash(fromMinutes, toMinutes);

  @override
  String toString() => 'WorkingHoursRange($fromMinutes-$toMinutes)';
}

/// 09:00 to 21:00 (BreakTimer has 09:00 to 18:00): a phone is in use
/// into the evening.
const WorkingHoursRange defaultWorkingRange = WorkingHoursRange(
  fromMinutes: 9 * 60,
  toMinutes: 21 * 60,
);

final class WorkingHours {
  const WorkingHours({required this.enabled, required this.ranges});

  final bool enabled;
  final List<WorkingHoursRange> ranges;

  WorkingHours copyWith({bool? enabled, List<WorkingHoursRange>? ranges}) =>
      WorkingHours(
        enabled: enabled ?? this.enabled,
        ranges: ranges ?? this.ranges,
      );

  Map<String, Object?> toJson() => {
    'enabled': enabled,
    'ranges': [for (final r in ranges) r.toJson()],
  };

  @override
  bool operator ==(Object other) {
    if (other is! WorkingHours ||
        other.enabled != enabled ||
        other.ranges.length != ranges.length) {
      return false;
    }
    for (var i = 0; i < ranges.length; i++) {
      if (other.ranges[i] != ranges[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(enabled, Object.hashAll(ranges));
}

/// The seven per-day keys, Monday first, as in BreakTimer's `daysConfig`.
enum Weekday {
  monday('workingHoursMonday', 'Monday', DateTime.monday),
  tuesday('workingHoursTuesday', 'Tuesday', DateTime.tuesday),
  wednesday('workingHoursWednesday', 'Wednesday', DateTime.wednesday),
  thursday('workingHoursThursday', 'Thursday', DateTime.thursday),
  friday('workingHoursFriday', 'Friday', DateTime.friday),
  saturday('workingHoursSaturday', 'Saturday', DateTime.saturday),
  sunday('workingHoursSunday', 'Sunday', DateTime.sunday);

  const Weekday(this.key, this.label, this.dartWeekday);

  final String key;
  final String label;
  final int dartWeekday;

  static Weekday of(DateTime time) =>
      values.firstWhere((d) => d.dartWeekday == time.weekday);
}

const WorkingHours _weekdayDefault = WorkingHours(
  enabled: true,
  ranges: [defaultWorkingRange],
);
// Blink: weekends too, as phones are used every day.
const WorkingHours _weekendDefault = WorkingHours(
  enabled: true,
  ranges: [defaultWorkingRange],
);

final class Settings {
  const Settings({
    this.autoLaunch = true,
    this.breaksEnabled = true,
    this.trayTextEnabled = true,
    this.trayTextMode = TrayTextMode.timeToNextBreak,
    this.notificationType = NotificationType.popup,
    this.breakFrequencySeconds = 20 * 60,
    this.breakLengthSeconds = 20,
    this.postponeLengthSeconds = 3 * 60,
    this.postponeLimit = 0,
    this.workingHoursEnabled = true,
    this.workingHours = const {
      Weekday.monday: _weekdayDefault,
      Weekday.tuesday: _weekdayDefault,
      Weekday.wednesday: _weekdayDefault,
      Weekday.thursday: _weekdayDefault,
      Weekday.friday: _weekdayDefault,
      Weekday.saturday: _weekendDefault,
      Weekday.sunday: _weekendDefault,
    },
    this.idleResetEnabled = true,
    this.idleResetLengthSeconds = 2 * 60,
    this.idleResetNotification = false,
    this.soundType = SoundType.nudge,
    this.breakSoundVolume = 0.7,
    this.playSoundsWhenSilenced = false,
    this.pauseMediaDuringBreaks = true,
    this.breakMascot = true,
    this.highlightColor = HighlightColor.sage,
    this.appTheme = AppTheme.device,
    this.breakTitle = 'Time for a break.',
    this.breakMessage = 'Rest your eyes.\nStretch your legs.\nBreathe. Relax.',
    this.backgroundColor = '#141414',
    this.textColor = '#f4f4f3',
    this.showBackdrop = true,
    this.backdropOpacity = 0.7,
    this.endBreakEnabled = true,
    this.skipBreakEnabled = false,
    this.postponeBreakEnabled = true,
    this.immediatelyStartBreaks = true,
  });

  final bool autoLaunch;
  final bool breaksEnabled;
  final bool trayTextEnabled;
  final TrayTextMode trayTextMode;
  final NotificationType notificationType;
  final int breakFrequencySeconds;
  final int breakLengthSeconds;
  final int postponeLengthSeconds;
  final int postponeLimit;
  final bool workingHoursEnabled;
  final Map<Weekday, WorkingHours> workingHours;
  final bool idleResetEnabled;
  final int idleResetLengthSeconds;
  final bool idleResetNotification;
  final SoundType soundType;
  final double breakSoundVolume;
  final bool playSoundsWhenSilenced;

  /// Take audio focus while a break runs, so music and video pause and
  /// resume after it.
  final bool pauseMediaDuringBreaks;

  /// The mascot blinks once in the ring as a full-screen break starts.
  final bool breakMascot;
  final HighlightColor highlightColor;
  final AppTheme appTheme;
  final String breakTitle;
  final String breakMessage;
  final String backgroundColor;
  final String textColor;
  final bool showBackdrop;
  final double backdropOpacity;
  final bool endBreakEnabled;
  final bool skipBreakEnabled;
  final bool postponeBreakEnabled;
  final bool immediatelyStartBreaks;

  static const Settings defaults = Settings();

  static const int maxTitleLength = 200;
  static const int maxMessageLength = 2000;

  WorkingHours hoursFor(Weekday day) => workingHours[day]!;

  Settings copyWith({
    bool? autoLaunch,
    bool? breaksEnabled,
    bool? trayTextEnabled,
    TrayTextMode? trayTextMode,
    NotificationType? notificationType,
    int? breakFrequencySeconds,
    int? breakLengthSeconds,
    int? postponeLengthSeconds,
    int? postponeLimit,
    bool? workingHoursEnabled,
    Map<Weekday, WorkingHours>? workingHours,
    bool? idleResetEnabled,
    int? idleResetLengthSeconds,
    bool? idleResetNotification,
    SoundType? soundType,
    double? breakSoundVolume,
    bool? playSoundsWhenSilenced,
    bool? pauseMediaDuringBreaks,
    bool? breakMascot,
    HighlightColor? highlightColor,
    AppTheme? appTheme,
    String? breakTitle,
    String? breakMessage,
    String? backgroundColor,
    String? textColor,
    bool? showBackdrop,
    double? backdropOpacity,
    bool? endBreakEnabled,
    bool? skipBreakEnabled,
    bool? postponeBreakEnabled,
    bool? immediatelyStartBreaks,
  }) => Settings(
    autoLaunch: autoLaunch ?? this.autoLaunch,
    breaksEnabled: breaksEnabled ?? this.breaksEnabled,
    trayTextEnabled: trayTextEnabled ?? this.trayTextEnabled,
    trayTextMode: trayTextMode ?? this.trayTextMode,
    notificationType: notificationType ?? this.notificationType,
    breakFrequencySeconds: breakFrequencySeconds ?? this.breakFrequencySeconds,
    breakLengthSeconds: breakLengthSeconds ?? this.breakLengthSeconds,
    postponeLengthSeconds: postponeLengthSeconds ?? this.postponeLengthSeconds,
    postponeLimit: postponeLimit ?? this.postponeLimit,
    workingHoursEnabled: workingHoursEnabled ?? this.workingHoursEnabled,
    workingHours: workingHours ?? this.workingHours,
    idleResetEnabled: idleResetEnabled ?? this.idleResetEnabled,
    idleResetLengthSeconds:
        idleResetLengthSeconds ?? this.idleResetLengthSeconds,
    idleResetNotification: idleResetNotification ?? this.idleResetNotification,
    soundType: soundType ?? this.soundType,
    breakSoundVolume: breakSoundVolume ?? this.breakSoundVolume,
    playSoundsWhenSilenced:
        playSoundsWhenSilenced ?? this.playSoundsWhenSilenced,
    pauseMediaDuringBreaks:
        pauseMediaDuringBreaks ?? this.pauseMediaDuringBreaks,
    breakMascot: breakMascot ?? this.breakMascot,
    highlightColor: highlightColor ?? this.highlightColor,
    appTheme: appTheme ?? this.appTheme,
    breakTitle: breakTitle ?? this.breakTitle,
    breakMessage: breakMessage ?? this.breakMessage,
    backgroundColor: backgroundColor ?? this.backgroundColor,
    textColor: textColor ?? this.textColor,
    showBackdrop: showBackdrop ?? this.showBackdrop,
    backdropOpacity: backdropOpacity ?? this.backdropOpacity,
    endBreakEnabled: endBreakEnabled ?? this.endBreakEnabled,
    skipBreakEnabled: skipBreakEnabled ?? this.skipBreakEnabled,
    postponeBreakEnabled: postponeBreakEnabled ?? this.postponeBreakEnabled,
    immediatelyStartBreaks:
        immediatelyStartBreaks ?? this.immediatelyStartBreaks,
  );

  Settings withDay(Weekday day, WorkingHours hours) =>
      copyWith(workingHours: {...workingHours, day: hours});

  Map<String, Object?> toJson() => {
    'autoLaunch': autoLaunch,
    'breaksEnabled': breaksEnabled,
    'trayTextEnabled': trayTextEnabled,
    'trayTextMode': trayTextMode.wire,
    'notificationType': notificationType.wire,
    'breakFrequencySeconds': breakFrequencySeconds,
    'breakLengthSeconds': breakLengthSeconds,
    'postponeLengthSeconds': postponeLengthSeconds,
    'postponeLimit': postponeLimit,
    'workingHoursEnabled': workingHoursEnabled,
    for (final day in Weekday.values) day.key: hoursFor(day).toJson(),
    'idleResetEnabled': idleResetEnabled,
    'idleResetLengthSeconds': idleResetLengthSeconds,
    'idleResetNotification': idleResetNotification,
    'soundType': soundType.wire,
    'breakSoundVolume': breakSoundVolume,
    'playSoundsWhenSilenced': playSoundsWhenSilenced,
    'pauseMediaDuringBreaks': pauseMediaDuringBreaks,
    'breakMascot': breakMascot,
    'highlightColor': highlightColor.wire,
    'appTheme': appTheme.wire,
    'breakTitle': breakTitle,
    'breakMessage': breakMessage,
    'backgroundColor': backgroundColor,
    'textColor': textColor,
    'showBackdrop': showBackdrop,
    'backdropOpacity': backdropOpacity,
    'endBreakEnabled': endBreakEnabled,
    'skipBreakEnabled': skipBreakEnabled,
    'postponeBreakEnabled': postponeBreakEnabled,
    'immediatelyStartBreaks': immediatelyStartBreaks,
  };

  /// Reads settings, replacing every missing or invalid field by its default
  /// (fixes E22 and E23). [onInvalid] receives one message per replaced
  /// field that was present but invalid, so callers can log it (missing
  /// fields are the normal way new settings reach existing users and are
  /// not reported).
  static Settings fromJson(
    Map<String, Object?> json, {
    void Function(String message)? onInvalid,
  }) {
    const d = Settings.defaults;

    T read<T>(String key, T fallback, T? Function(Object? raw) parse) {
      if (!json.containsKey(key)) return fallback;
      final value = parse(json[key]);
      if (value == null) {
        onInvalid?.call(
          'Invalid setting $key=${json[key]}, using default $fallback',
        );
        return fallback;
      }
      return value;
    }

    bool? asBool(Object? v) => v is bool ? v : null;
    int? asSeconds(Object? v) =>
        v is num && v == v.roundToDouble() && v >= 0 && v <= maxDurationSeconds
        ? v.toInt()
        : null;
    double? asFraction(Object? v, double min) =>
        v is num && v >= min && v <= 1 ? v.toDouble() : null;
    String? asText(Object? v, int max) =>
        v is String && v.length <= max ? v : null;
    String? asColor(Object? v) =>
        v is String && RegExp(r'^#[0-9a-fA-F]{6}$').hasMatch(v)
        ? v.toLowerCase()
        : null;

    WorkingHours? asHours(Object? v) {
      if (v is! Map) return null;
      final enabled = v['enabled'];
      final ranges = v['ranges'];
      if (enabled is! bool || ranges is! List || ranges.isEmpty) return null;
      final parsed = <WorkingHoursRange>[];
      for (final r in ranges) {
        if (r is! Map) return null;
        final from = r['fromMinutes'];
        final to = r['toMinutes'];
        if (from is! int || to is! int) return null;
        final range = WorkingHoursRange(fromMinutes: from, toMinutes: to);
        if (!range.isValid) return null;
        parsed.add(range);
      }
      return WorkingHours(enabled: enabled, ranges: List.unmodifiable(parsed));
    }

    return Settings(
      autoLaunch: read('autoLaunch', d.autoLaunch, asBool),
      breaksEnabled: read('breaksEnabled', d.breaksEnabled, asBool),
      trayTextEnabled: read('trayTextEnabled', d.trayTextEnabled, asBool),
      trayTextMode: read(
        'trayTextMode',
        d.trayTextMode,
        (v) => _byWire(TrayTextMode.values, v, (e) => e.wire),
      ),
      notificationType: read(
        'notificationType',
        d.notificationType,
        (v) => _byWire(NotificationType.values, v, (e) => e.wire),
      ),
      breakFrequencySeconds: read(
        'breakFrequencySeconds',
        d.breakFrequencySeconds,
        asSeconds,
      ),
      breakLengthSeconds: read(
        'breakLengthSeconds',
        d.breakLengthSeconds,
        asSeconds,
      ),
      postponeLengthSeconds: read(
        'postponeLengthSeconds',
        d.postponeLengthSeconds,
        asSeconds,
      ),
      postponeLimit: read(
        'postponeLimit',
        d.postponeLimit,
        (v) => v is int && v >= 0 && v <= 5 ? v : null,
      ),
      workingHoursEnabled: read(
        'workingHoursEnabled',
        d.workingHoursEnabled,
        asBool,
      ),
      workingHours: {
        for (final day in Weekday.values)
          day: read(day.key, d.hoursFor(day), asHours),
      },
      idleResetEnabled: read('idleResetEnabled', d.idleResetEnabled, asBool),
      idleResetLengthSeconds: read(
        'idleResetLengthSeconds',
        d.idleResetLengthSeconds,
        asSeconds,
      ),
      idleResetNotification: read(
        'idleResetNotification',
        d.idleResetNotification,
        asBool,
      ),
      soundType: read('soundType', d.soundType, SoundType.fromWire),
      breakSoundVolume: read(
        'breakSoundVolume',
        d.breakSoundVolume,
        (v) => asFraction(v, 0),
      ),
      playSoundsWhenSilenced: read(
        'playSoundsWhenSilenced',
        d.playSoundsWhenSilenced,
        asBool,
      ),
      pauseMediaDuringBreaks: read(
        'pauseMediaDuringBreaks',
        d.pauseMediaDuringBreaks,
        asBool,
      ),
      breakMascot: read('breakMascot', d.breakMascot, asBool),
      highlightColor: read(
        'highlightColor',
        d.highlightColor,
        (v) => _byWire(HighlightColor.values, v, (e) => e.wire),
      ),
      appTheme: read(
        'appTheme',
        d.appTheme,
        (v) => _byWire(AppTheme.values, v, (e) => e.wire),
      ),
      breakTitle: read(
        'breakTitle',
        d.breakTitle,
        (v) => asText(v, maxTitleLength),
      ),
      breakMessage: read(
        'breakMessage',
        d.breakMessage,
        (v) => asText(v, maxMessageLength),
      ),
      backgroundColor: read('backgroundColor', d.backgroundColor, asColor),
      textColor: read('textColor', d.textColor, asColor),
      showBackdrop: read('showBackdrop', d.showBackdrop, asBool),
      backdropOpacity: read(
        'backdropOpacity',
        d.backdropOpacity,
        (v) => asFraction(v, 0.2),
      ),
      endBreakEnabled: read('endBreakEnabled', d.endBreakEnabled, asBool),
      skipBreakEnabled: read('skipBreakEnabled', d.skipBreakEnabled, asBool),
      postponeBreakEnabled: read(
        'postponeBreakEnabled',
        d.postponeBreakEnabled,
        asBool,
      ),
      immediatelyStartBreaks: read(
        'immediatelyStartBreaks',
        d.immediatelyStartBreaks,
        asBool,
      ),
    );
  }

  @override
  bool operator ==(Object other) {
    if (other is! Settings) return false;
    for (final day in Weekday.values) {
      if (other.hoursFor(day) != hoursFor(day)) return false;
    }
    return other.autoLaunch == autoLaunch &&
        other.breaksEnabled == breaksEnabled &&
        other.trayTextEnabled == trayTextEnabled &&
        other.trayTextMode == trayTextMode &&
        other.notificationType == notificationType &&
        other.breakFrequencySeconds == breakFrequencySeconds &&
        other.breakLengthSeconds == breakLengthSeconds &&
        other.postponeLengthSeconds == postponeLengthSeconds &&
        other.postponeLimit == postponeLimit &&
        other.workingHoursEnabled == workingHoursEnabled &&
        other.idleResetEnabled == idleResetEnabled &&
        other.idleResetLengthSeconds == idleResetLengthSeconds &&
        other.idleResetNotification == idleResetNotification &&
        other.soundType == soundType &&
        other.breakSoundVolume == breakSoundVolume &&
        other.playSoundsWhenSilenced == playSoundsWhenSilenced &&
        other.pauseMediaDuringBreaks == pauseMediaDuringBreaks &&
        other.breakMascot == breakMascot &&
        other.highlightColor == highlightColor &&
        other.appTheme == appTheme &&
        other.breakTitle == breakTitle &&
        other.breakMessage == breakMessage &&
        other.backgroundColor == backgroundColor &&
        other.textColor == textColor &&
        other.showBackdrop == showBackdrop &&
        other.backdropOpacity == backdropOpacity &&
        other.endBreakEnabled == endBreakEnabled &&
        other.skipBreakEnabled == skipBreakEnabled &&
        other.postponeBreakEnabled == postponeBreakEnabled &&
        other.immediatelyStartBreaks == immediatelyStartBreaks;
  }

  @override
  int get hashCode => Object.hashAll([
    autoLaunch,
    breaksEnabled,
    trayTextEnabled,
    trayTextMode,
    notificationType,
    breakFrequencySeconds,
    breakLengthSeconds,
    postponeLengthSeconds,
    postponeLimit,
    workingHoursEnabled,
    for (final day in Weekday.values) hoursFor(day),
    idleResetEnabled,
    idleResetLengthSeconds,
    idleResetNotification,
    soundType,
    breakSoundVolume,
    playSoundsWhenSilenced,
    pauseMediaDuringBreaks,
    breakMascot,
    highlightColor,
    appTheme,
    breakTitle,
    breakMessage,
    backgroundColor,
    textColor,
    showBackdrop,
    backdropOpacity,
    endBreakEnabled,
    skipBreakEnabled,
    postponeBreakEnabled,
    immediatelyStartBreaks,
  ]);
}
