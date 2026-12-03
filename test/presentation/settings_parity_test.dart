// PRD Chapter 9 D01, D02, D05: every control of Study Table 6.2, with the
// Android wording of PRD Table 6.2, and every "disabled when" rule.
import 'package:blink/domain/settings.dart';
import 'package:blink/presentation/settings/settings_screen.dart';
import 'package:blink/presentation/widgets/settings_card.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_bridge.dart';

Finder _card(String title) => find.ancestor(
  of: find.descendant(of: find.byType(Card), matching: find.text(title)),
  matching: find.byType(Card),
);

/// Whether the labelled control inside [card] is enabled.
bool _enabled(WidgetTester tester, String card, String label) {
  final field = find.descendant(
    of: _card(card).first,
    matching: find.byWidgetPredicate(
      (w) =>
          (w is LabeledField && w.label == label) ||
          (w is SwitchRow && w.label == label),
    ),
  );
  expect(field, findsOneWidget, reason: '$card > $label');
  return switch (tester.widget(field)) {
    final LabeledField f => f.enabled,
    final SwitchRow r => r.enabled,
    _ => throw StateError('unreachable'),
  };
}

bool _headerEnabled(WidgetTester tester, String card) =>
    tester
        .widget<Switch>(
          find
              .descendant(of: _card(card).first, matching: find.byType(Switch))
              .first,
        )
        .onChanged !=
    null;

Future<void> _show(WidgetTester tester, Settings saved, [String? tab]) async {
  await pumpWith(
    tester,
    FakeBridge(saved: saved),
    child: const SettingsScreen(),
  );
  if (tab != null) await openTab(tester, tab);
}

Future<void> _expectTexts(WidgetTester tester, List<String> texts) async {
  for (final t in texts) {
    await reveal(tester, find.text(t).first);
    expect(find.text(t), findsWidgets, reason: t);
  }
}

void main() {
  testWidgets('D01 General tab labels', (tester) async {
    await _show(tester, Settings.defaults);
    await _expectTexts(tester, const [
      'Breaks',
      'Type',
      'Frequency',
      'Length',
      'Title',
      'Message',
      'Smart Breaks',
      'Automatically detect natural breaks (screen off or locked) and '
          'reset the break timer.',
      'Minimum idle time',
      'Show notification when break automatically detected',
      'Snooze',
      'Snoozing allows you to postpone breaks when busy.',
      'Limit',
      'Skip',
      'Allow skipping breaks entirely without rescheduling them.',
      'Advanced',
      'Immediately start breaks',
      'Allow ending break early',
    ]);
  });

  testWidgets('D01 Type and Limit option lists', (tester) async {
    await _show(tester, Settings.defaults);
    final type = tester.widget<DropdownMenu<NotificationType>>(
      find.byKey(const ValueKey('notification-type')),
    );
    expect(type.dropdownMenuEntries.map((e) => e.label), [
      'Popup break',
      'Simple notification',
    ]);
    await reveal(tester, find.byKey(const ValueKey('postpone-limit')));
    final limit = tester.widget<DropdownMenu<int>>(
      find.byKey(const ValueKey('postpone-limit')),
    );
    expect(limit.dropdownMenuEntries.map((e) => e.label), [
      '1',
      '2',
      '3',
      '4',
      '5',
      'No limit',
    ]);
  });

  testWidgets('D01 Working Hours tab labels', (tester) async {
    await _show(tester, Settings.defaults, 'Working Hours');
    await _expectTexts(tester, const [
      'Only show breaks during your configured work schedule.',
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ]);
  });

  testWidgets('D01 Customization tab labels', (tester) async {
    await _show(tester, Settings.defaults, 'Customization');
    await _expectTexts(tester, const [
      'Theme',
      'Reset',
      'Audio',
      'Break sound',
      'Break sound volume',
      'Backdrop',
      'Show a colored overlay behind break windows to limit distractions.',
      'Opacity',
    ]);
    // Colour buttons show their label with the current hex.
    expect(find.textContaining('Primary color'), findsOneWidget);
    expect(find.textContaining('Text color'), findsOneWidget);
  });

  testWidgets('D01 System tab labels (PRD Table 6.2 wording)', (tester) async {
    await _show(tester, Settings.defaults, 'System');
    await _expectTexts(tester, const [
      'Start at boot',
      'Automatically start Blink when your device starts.',
      'Status Text',
      'Show timing information in the status notification and Quick '
          'Settings tile.',
      'Text',
    ]);
  });

  testWidgets('D02 breaks off disables the Breaks fields', (tester) async {
    await _show(tester, Settings.defaults.copyWith(breaksEnabled: false));
    for (final label in ['Type', 'Frequency', 'Length', 'Title', 'Message']) {
      expect(_enabled(tester, 'Breaks', label), isFalse, reason: label);
    }
    expect(_headerEnabled(tester, 'Breaks'), isTrue);
  });

  testWidgets('D02 breaks off disables the Working Hours switch', (
    tester,
  ) async {
    await _show(
      tester,
      Settings.defaults.copyWith(breaksEnabled: false),
      'Working Hours',
    );
    expect(_headerEnabled(tester, 'Working Hours'), isFalse);
  });

  testWidgets('D02 notification type disables Length, immediate start and '
      'backdrop', (tester) async {
    final saved = Settings.defaults.copyWith(
      notificationType: NotificationType.notification,
    );
    await _show(tester, saved);
    expect(_enabled(tester, 'Breaks', 'Length'), isFalse);
    expect(_enabled(tester, 'Breaks', 'Frequency'), isTrue);
    await reveal(tester, find.text('Advanced'));
    expect(_enabled(tester, 'Advanced', 'Immediately start breaks'), isFalse);
    expect(_enabled(tester, 'Advanced', 'Allow ending break early'), isTrue);
    await openTab(tester, 'Customization');
    await reveal(tester, find.text('Opacity'));
    expect(_headerEnabled(tester, 'Backdrop'), isFalse);
  });

  testWidgets('D02 Smart Breaks and Snooze off disable their fields', (
    tester,
  ) async {
    await _show(
      tester,
      Settings.defaults.copyWith(
        idleResetEnabled: false,
        postponeBreakEnabled: false,
      ),
    );
    await reveal(tester, find.text('Minimum idle time'));
    expect(_enabled(tester, 'Smart Breaks', 'Minimum idle time'), isFalse);
    expect(
      _enabled(
        tester,
        'Smart Breaks',
        'Show notification when break automatically detected',
      ),
      isFalse,
    );
    await reveal(tester, find.text('Limit'));
    expect(_enabled(tester, 'Snooze', 'Length'), isFalse);
    expect(_enabled(tester, 'Snooze', 'Limit'), isFalse);
    expect(_headerEnabled(tester, 'Snooze'), isTrue);
  });

  testWidgets('D02 backdrop off disables Opacity; status text off disables '
      'Text', (tester) async {
    await _show(
      tester,
      Settings.defaults.copyWith(showBackdrop: false, trayTextEnabled: false),
      'Customization',
    );
    await reveal(tester, find.text('Opacity'));
    expect(_enabled(tester, 'Backdrop', 'Opacity'), isFalse);
    expect(_headerEnabled(tester, 'Backdrop'), isTrue);
    await openTab(tester, 'System');
    expect(_enabled(tester, 'Status Text', 'Text'), isFalse);
  });

  testWidgets('D05 Reset restores the desktop colours and opacity', (
    tester,
  ) async {
    final bridge = FakeBridge(
      saved: Settings.defaults.copyWith(
        backgroundColor: '#000000',
        textColor: '#123456',
        backdropOpacity: 0.3,
      ),
    );
    await pumpWith(tester, bridge, child: const SettingsScreen());
    await openTab(tester, 'Customization');
    await tester.tap(find.text('Reset'));
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(bridge.saved.backgroundColor.toLowerCase(), '#16a085');
    expect(bridge.saved.textColor.toLowerCase(), '#ffffff');
    expect(bridge.saved.backdropOpacity, 0.7);
  });
}
