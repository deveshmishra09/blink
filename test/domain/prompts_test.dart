// Rules for the in-app reminders (rate Blink, Unrestricted battery):
// when each is due, how often, and what each answer does. The widget side
// (sheet and card on Home) is in test/presentation/prompts_test.dart.
import 'package:blink/domain/prompts.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final t0 = DateTime(2026, 12, 1, 10);
  final seen = PromptState(firstSeen: t0, daysUsed: 1, lastDayUsed: t0);

  PromptKind? due(
    PromptState s,
    DateTime now, {
    bool exempt = false,
    bool restricted = false,
    bool onBreak = false,
  }) => duePrompt(
    s,
    now: now,
    batteryExempt: exempt,
    batteryRestricted: restricted,
    onBreak: onBreak,
  );

  group('battery', () {
    test('waits two days after first seen', () {
      expect(due(seen, t0.add(const Duration(days: 1))), isNull);
      expect(due(seen, t0.add(batteryFirstDelay)), PromptKind.battery);
    });

    test('only while the exemption is missing', () {
      final later = t0.add(const Duration(days: 3));
      expect(due(seen, later, exempt: true), isNull);
    });

    test('not when Restricted: the Home warning covers that', () {
      final later = t0.add(const Duration(days: 3));
      expect(due(seen, later, restricted: true), isNull);
    });

    test('Later waits seven days; the action too, as it may be undone', () {
      final at = t0.add(const Duration(days: 3));
      for (final answer in [PromptAnswer.later, PromptAnswer.action]) {
        final s = answerPrompt(seen, PromptKind.battery, answer, at);
        expect(due(s, at.add(const Duration(days: 6))), isNull);
        expect(due(s, at.add(batterySnooze)), PromptKind.battery);
      }
    });

    test("Don't show again is for good", () {
      final at = t0.add(const Duration(days: 3));
      final s = answerPrompt(seen, PromptKind.battery, PromptAnswer.never, at);
      expect(due(s, at.add(const Duration(days: 400))), isNull);
    });
  });

  group('rate', () {
    PromptState used(int days) => seen.copyWith(daysUsed: days);
    final week = t0.add(rateFirstDelay);

    test('needs seven days and five days of use', () {
      expect(due(used(5), week, exempt: true), PromptKind.rate);
      expect(due(used(4), week, exempt: true), isNull);
      expect(
        due(used(9), week.subtract(const Duration(hours: 1)), exempt: true),
        isNull,
      );
    });

    test('Later waits fourteen days; Rate ends it', () {
      final later = answerPrompt(
        used(5),
        PromptKind.rate,
        PromptAnswer.later,
        week,
      );
      expect(
        due(later, week.add(const Duration(days: 13)), exempt: true),
        isNull,
      );
      expect(due(later, week.add(rateSnooze), exempt: true), PromptKind.rate);
      final rated = answerPrompt(
        used(5),
        PromptKind.rate,
        PromptAnswer.action,
        week,
      );
      expect(
        due(rated, week.add(const Duration(days: 400)), exempt: true),
        isNull,
      );
    });
  });

  test('battery comes first, and one prompt a day at most', () {
    final s = seen.copyWith(daysUsed: 8);
    final at = t0.add(const Duration(days: 8));
    expect(due(s, at), PromptKind.battery);
    final answered = answerPrompt(
      s,
      PromptKind.battery,
      PromptAnswer.later,
      at,
    );
    expect(due(answered, at.add(const Duration(hours: 23))), isNull);
    expect(due(answered, at.add(promptGap)), PromptKind.rate);
  });

  test('nothing during a break or before first seen', () {
    final at = t0.add(const Duration(days: 8));
    expect(due(seen, at, onBreak: true), isNull);
    expect(due(const PromptState(), at), isNull);
  });

  test('recordOpen counts each calendar day once', () {
    var s = recordOpen(const PromptState(), t0);
    expect(s.firstSeen, t0);
    expect(s.daysUsed, 1);
    s = recordOpen(s, t0.add(const Duration(hours: 5)));
    expect(s.daysUsed, 1);
    s = recordOpen(s, t0.add(const Duration(days: 1)));
    expect(s.daysUsed, 2);
    expect(s.firstSeen, t0);
  });

  test('round-trips through JSON; junk starts fresh', () {
    final s = answerPrompt(
      recordOpen(const PromptState(), t0),
      PromptKind.rate,
      PromptAnswer.never,
      t0,
    );
    final back = PromptState.fromJson(s.toJson());
    expect(back.toJson(), s.toJson());
    expect(PromptState.fromJson('nope').toJson(), const PromptState().toJson());
  });
}
