/// In-app reminders: set battery use to Unrestricted, add a home-screen
/// widget, and rate Blink.
///
/// Pure rules, no Flutter: [duePrompt] says which prompt, if any, to show
/// now, from the saved [PromptState], the current permission state and the
/// clock. The UI calls it on every Home open and resume, so the condition
/// (for battery: the exemption is still missing) is checked against the
/// permission state read at that moment, never a cached answer.
library;

enum PromptKind { battery, widgets, rate }

/// How long a prompt waits after "Remind me later", and after its action
/// when the condition may still hold (battery opened but not allowed).
const batterySnooze = Duration(days: 7);
const rateSnooze = Duration(days: 14);
const widgetsSnooze = Duration(days: 14);

/// The first prompt waits this long after Blink was first set up.
const batteryFirstDelay = Duration(days: 2);
const rateFirstDelay = Duration(days: 7);
const widgetsFirstDelay = Duration(days: 3);

/// Rate also needs Blink opened on this many different days.
const rateMinDaysUsed = 5;

/// No two prompts, of any kind, within this gap.
const promptGap = Duration(hours: 24);

final class PromptRecord {
  const PromptRecord({this.snoozedUntil, this.never = false});

  /// Not shown before this time.
  final DateTime? snoozedUntil;

  /// "Don't show again", or the action that settles it for good (Rate).
  final bool never;

  Map<String, Object?> toJson() => {
    'snoozedUntil': snoozedUntil?.millisecondsSinceEpoch,
    'never': never,
  };

  static PromptRecord fromJson(Object? json) {
    if (json is! Map) return const PromptRecord();
    final until = json['snoozedUntil'];
    return PromptRecord(
      snoozedUntil: until is int
          ? DateTime.fromMillisecondsSinceEpoch(until)
          : null,
      never: json['never'] == true,
    );
  }
}

final class PromptState {
  const PromptState({
    this.firstSeen,
    this.lastDayUsed,
    this.daysUsed = 0,
    this.lastShown,
    this.battery = const PromptRecord(),
    this.widgets = const PromptRecord(),
    this.rate = const PromptRecord(),
  });

  /// The first Home open after onboarding.
  final DateTime? firstSeen;

  /// The last calendar day Blink was opened, and how many different days.
  final DateTime? lastDayUsed;
  final int daysUsed;

  /// When any prompt was last shown (for [promptGap]).
  final DateTime? lastShown;

  final PromptRecord battery;
  final PromptRecord widgets;
  final PromptRecord rate;

  PromptRecord recordOf(PromptKind k) => switch (k) {
    PromptKind.battery => battery,
    PromptKind.widgets => widgets,
    PromptKind.rate => rate,
  };

  PromptState copyWith({
    DateTime? firstSeen,
    DateTime? lastDayUsed,
    int? daysUsed,
    DateTime? lastShown,
    PromptRecord? battery,
    PromptRecord? widgets,
    PromptRecord? rate,
  }) => PromptState(
    firstSeen: firstSeen ?? this.firstSeen,
    lastDayUsed: lastDayUsed ?? this.lastDayUsed,
    daysUsed: daysUsed ?? this.daysUsed,
    lastShown: lastShown ?? this.lastShown,
    battery: battery ?? this.battery,
    widgets: widgets ?? this.widgets,
    rate: rate ?? this.rate,
  );

  PromptState withRecord(PromptKind k, PromptRecord r) => switch (k) {
    PromptKind.battery => copyWith(battery: r),
    PromptKind.widgets => copyWith(widgets: r),
    PromptKind.rate => copyWith(rate: r),
  };

  Map<String, Object?> toJson() => {
    'firstSeen': firstSeen?.millisecondsSinceEpoch,
    'lastDayUsed': lastDayUsed?.millisecondsSinceEpoch,
    'daysUsed': daysUsed,
    'lastShown': lastShown?.millisecondsSinceEpoch,
    'battery': battery.toJson(),
    'widgets': widgets.toJson(),
    'rate': rate.toJson(),
  };

  /// Anything unreadable starts fresh rather than failing Home.
  static PromptState fromJson(Object? json) {
    if (json is! Map) return const PromptState();
    DateTime? time(String k) => switch (json[k]) {
      final int ms => DateTime.fromMillisecondsSinceEpoch(ms),
      _ => null,
    };
    final days = json['daysUsed'];
    return PromptState(
      firstSeen: time('firstSeen'),
      lastDayUsed: time('lastDayUsed'),
      daysUsed: days is int ? days : 0,
      lastShown: time('lastShown'),
      battery: PromptRecord.fromJson(json['battery']),
      widgets: PromptRecord.fromJson(json['widgets']),
      rate: PromptRecord.fromJson(json['rate']),
    );
  }
}

DateTime _day(DateTime t) => DateTime(t.year, t.month, t.day);

/// Records an open of Home at [now]: sets [PromptState.firstSeen] once and
/// counts a new calendar day at most once.
PromptState recordOpen(PromptState s, DateTime now) {
  final today = _day(now);
  final newDay = s.lastDayUsed == null || _day(s.lastDayUsed!) != today;
  return s.copyWith(
    firstSeen: s.firstSeen ?? now,
    lastDayUsed: newDay ? today : null,
    daysUsed: newDay ? s.daysUsed + 1 : null,
  );
}

/// The prompt to show now, or null. Battery comes first: it protects the
/// breaks themselves; then widgets, then rate.
///
/// - battery: only while Blink is not exempt from battery optimisation and
///   not Restricted (Restricted has its own Home warning, which cannot be
///   turned off), [batteryFirstDelay] after [PromptState.firstSeen].
/// - widgets: [widgetsFirstDelay] after first seen, only while no Blink
///   widget is on the home screen and the launcher can add one.
/// - rate: [rateFirstDelay] after first seen and [rateMinDaysUsed] days of
///   use.
/// - neither during a break, nor within [promptGap] of the last prompt, nor
///   before its snooze ends, nor after "Don't show again".
PromptKind? duePrompt(
  PromptState s, {
  required DateTime now,
  required bool batteryExempt,
  required bool batteryRestricted,
  bool hasWidget = true,
  bool canPinWidgets = false,
  bool onBreak = false,
}) {
  final first = s.firstSeen;
  if (first == null || onBreak) return null;
  if (s.lastShown != null && now.difference(s.lastShown!) < promptGap) {
    return null;
  }
  bool open(PromptRecord r) =>
      !r.never && (r.snoozedUntil == null || !now.isBefore(r.snoozedUntil!));
  if (!batteryExempt &&
      !batteryRestricted &&
      open(s.battery) &&
      now.difference(first) >= batteryFirstDelay) {
    return PromptKind.battery;
  }
  if (!hasWidget &&
      canPinWidgets &&
      open(s.widgets) &&
      now.difference(first) >= widgetsFirstDelay) {
    return PromptKind.widgets;
  }
  if (open(s.rate) &&
      s.daysUsed >= rateMinDaysUsed &&
      now.difference(first) >= rateFirstDelay) {
    return PromptKind.rate;
  }
  return null;
}

/// A Blink widget is on the home screen: the widgets prompt is done for
/// good, even if the widget is removed later (the user knows they exist).
PromptState notePlacedWidget(PromptState s) =>
    s.widgets.never ? s : s.copyWith(widgets: const PromptRecord(never: true));

enum PromptAnswer { action, later, never }

/// The state after the user answers [kind] at [now]. "Shown" is recorded
/// here too, so a prompt dismissed by a swipe counts as Later.
PromptState answerPrompt(
  PromptState s,
  PromptKind kind,
  PromptAnswer answer,
  DateTime now,
) {
  final snooze = switch (kind) {
    PromptKind.battery => batterySnooze,
    PromptKind.widgets => widgetsSnooze,
    PromptKind.rate => rateSnooze,
  };
  final record = switch (answer) {
    PromptAnswer.never => const PromptRecord(never: true),
    // Rating settles it; opening battery settings or the widget sheet may
    // not (the user can back out), so they ask again after the snooze if
    // the condition still holds.
    PromptAnswer.action when kind == PromptKind.rate => const PromptRecord(
      never: true,
    ),
    _ => PromptRecord(snoozedUntil: now.add(snooze)),
  };
  return s.withRecord(kind, record).copyWith(lastShown: now);
}
