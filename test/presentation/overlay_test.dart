import 'package:blink/application/engine_commands.dart';
import 'package:blink/domain/break_state.dart';
import 'package:blink/domain/settings.dart';
import 'package:blink/overlay_main.dart';
import 'package:blink/platform/overlay_bridge.dart';
import 'package:blink/presentation/overlay/break_card.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

final class FakeOverlayBridge implements OverlayBridge {
  FakeOverlayBridge(this.initial);

  OverlayView? initial;
  final List<OverlayButton> pressed = [];
  int closedCalls = 0;
  late void Function(OverlayView) onView;
  late void Function() onClosing;

  @override
  Future<OverlayView?> current() async => initial;

  @override
  Future<void> closed() async => closedCalls++;

  @override
  Future<void> press(OverlayButton button) async => pressed.add(button);

  @override
  void listen({
    required void Function(OverlayView view) onView,
    required void Function() onClosing,
  }) {
    this.onView = onView;
    this.onClosing = onClosing;
  }
}

final start = DateTime(2026, 8, 24, 9);

BreakSession strip({bool snooze = true, bool skip = false}) => BreakSession(
  phase: BreakPhase.strip,
  phaseStartedAt: start,
  startedFromTray: false,
  showSnooze: snooze,
  showSkip: skip,
  timeSinceLastBreakSeconds: 28 * 60,
);

BreakSession breaking() => BreakSession(
  phase: BreakPhase.breaking,
  phaseStartedAt: start,
  endTime: start.add(const Duration(minutes: 2)),
  startedFromTray: false,
  showSnooze: false,
  showSkip: false,
  timeSinceLastBreakSeconds: 0,
);

Future<void> pumpOverlay(
  WidgetTester tester,
  FakeOverlayBridge bridge,
  DateTime Function() clock,
) async {
  await tester.pumpWidget(OverlayApp(bridge: bridge, clock: clock));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

void main() {
  // Real Urbanist metrics, so layout tests measure what users see.
  setUpAll(() async {
    final font = FontLoader('Urbanist');
    for (final w in ['Light', 'Regular', 'Medium', 'SemiBold', 'Bold']) {
      font.addFont(rootBundle.load('assets/fonts/Urbanist-$w.ttf'));
    }
    await font.load();
  });

  testWidgets('FR-OVL-3 strip grace then countdown, buttons by session', (
    tester,
  ) async {
    var now = start.add(const Duration(seconds: 10));
    final bridge = FakeOverlayBridge((
      session: strip(skip: true),
      settings: Settings.defaults,
      fullScreen: false,
    ));
    await pumpOverlay(tester, bridge, () => now);
    expect(find.text('Break when you’re ready'), findsOneWidget);
    expect(find.text('28m since last break'), findsOneWidget);
    expect(find.text('Start'), findsOneWidget);
    expect(find.text('Snooze'), findsOneWidget);
    expect(find.text('Skip'), findsOneWidget);

    now = start.add(const Duration(seconds: 75));
    await tester.pump(const Duration(milliseconds: 60));
    expect(find.text('Break in 45 s'), findsOneWidget);

    await tester.tap(find.text('Snooze'));
    expect(bridge.pressed, [OverlayButton.snooze]);
  });

  testWidgets('FR-OVL-6 break card text, end button and remaining time', (
    tester,
  ) async {
    var now = start.add(const Duration(seconds: 30));
    final bridge = FakeOverlayBridge((
      session: breaking(),
      settings: Settings.defaults,
      fullScreen: true,
    ));
    await pumpOverlay(tester, bridge, () => now);
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('Time for a break.'), findsOneWidget);
    expect(find.text('Slide to cancel break'), findsOneWidget);
    expect(find.text('01:30'), findsOneWidget);

    now = start.add(const Duration(seconds: 90));
    await tester.pump(const Duration(milliseconds: 60));
    expect(find.text('Slide to end break'), findsOneWidget);
    expect(find.text('00:30'), findsOneWidget);
    // A short drag springs home; a full slide ends the break.
    await tester.drag(find.byType(SlideToEnd), const Offset(60, 0));
    await tester.pump(const Duration(milliseconds: 400));
    expect(bridge.pressed, isEmpty);
    await tester.drag(find.byType(SlideToEnd), const Offset(600, 0));
    await tester.pump();
    expect(bridge.pressed, [OverlayButton.end]);
  });

  // The overlay lays out in design units (DesignScale), about 1.4 view
  // pixels each here: 640 tall lays out near 457, 420 near 300.
  for (final (height, cue) in [(640.0, true), (420.0, false)]) {
    testWidgets('breathing cue on a ${height.toInt()} tall landscape screen', (
      tester,
    ) async {
      tester.view.physicalSize =
          Size(1200, height) * tester.view.devicePixelRatio;
      addTearDown(tester.view.reset);
      // Past the mascot intro, so the cue would read "Breathe ...".
      final now = start.add(const Duration(seconds: 30));
      final bridge = FakeOverlayBridge((
        session: breaking(),
        settings: Settings.defaults.copyWith(breakMascot: false),
        fullScreen: true,
      ));
      await pumpOverlay(tester, bridge, () => now);
      await tester.pump(const Duration(seconds: 2));
      expect(
        find.textContaining(RegExp(r'^Breathe( in| out)?$')),
        cue ? findsOneWidget : findsNothing,
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('FR-OVL-5 card mode: Cancel break, then End break', (
    tester,
  ) async {
    var now = start.add(const Duration(seconds: 30));
    final bridge = FakeOverlayBridge((
      session: breaking(),
      settings: Settings.defaults,
      fullScreen: false,
    ));
    await pumpOverlay(tester, bridge, () => now);
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('Cancel break'), findsOneWidget);
    now = start.add(const Duration(seconds: 90));
    await tester.pump(const Duration(milliseconds: 60));
    await tester.tap(find.text('End break'));
    expect(bridge.pressed, [OverlayButton.end]);
  });

  testWidgets('strip switches to the break card on a new command', (
    tester,
  ) async {
    final bridge = FakeOverlayBridge((
      session: strip(),
      settings: Settings.defaults,
      fullScreen: false,
    ));
    await pumpOverlay(tester, bridge, () => start);
    bridge.onView((
      session: breaking(),
      settings: Settings.defaults.copyWith(endBreakEnabled: false),
      fullScreen: false,
    ));
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('Time for a break.'), findsOneWidget);
    expect(find.text('Cancel break'), findsNothing);
  });

  testWidgets('FR-OVL-7 closing animates then reports closed once', (
    tester,
  ) async {
    final bridge = FakeOverlayBridge((
      session: breaking(),
      settings: Settings.defaults,
      fullScreen: true,
    ));
    await pumpOverlay(tester, bridge, () => start);
    bridge
      ..onClosing()
      ..onClosing();
    await tester.pump(const Duration(milliseconds: 100));
    expect(bridge.closedCalls, 0);
    await tester.pump(const Duration(milliseconds: 500));
    expect(bridge.closedCalls, 1);
    expect(find.text('Time for a break.'), findsNothing);
  });

  test('backdrop opacity sets the break page between 85 and 100 percent', () {
    expect(breakPageAlpha(.2), closeTo(.85, 1e-9));
    expect(breakPageAlpha(.7), closeTo(.94375, 1e-9));
    expect(breakPageAlpha(1), closeTo(1, 1e-9));
  });

  test('backdrop colour scales each channel by 0.3', () {
    final c = backdropColor(const Color(0xFF16A085));
    expect((c.r * 255).round(), (0x16 * 0.3).round());
    expect((c.g * 255).round(), (0xA0 * 0.3).round());
    expect((c.b * 255).round(), (0x85 * 0.3).round());
  });

  testWidgets('the reminder card fits its window, actions under the text', (
    tester,
  ) async {
    // Status bar 24 + gap 10 + card 136 + shadow 28 (OverlayController).
    tester.view.physicalSize = const Size(392 * 3, 214 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final bridge = FakeOverlayBridge((
      session: strip(skip: true),
      settings: Settings.defaults,
      fullScreen: false,
    ));
    await pumpOverlay(tester, bridge, () => start);
    expect(tester.takeException(), isNull);
    final heading = tester.getTopLeft(find.text('Break when you’re ready'));
    final button = tester.getTopLeft(find.text('Start'));
    expect(button.dy, greaterThan(heading.dy));
    await tester.pump(const Duration(seconds: 2));
    final skip = tester.getRect(find.text('Skip'));
    expect(skip.bottom, lessThan(214));
    expect(skip.right, lessThan(392));
    // Taps on the card itself do nothing; only the buttons act.
    await tester.tap(find.text('Break when you’re ready'));
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('Skip'), findsOneWidget);
    expect(bridge.pressed, isEmpty);
  });

  group('long words never push the time or the slider away', () {
    final words = Settings.defaults.copyWith(
      breakTitle:
          'Time for a longer break, away from every screen nearby. ' * 3,
      breakMessage: List.filled(
        40,
        'Rest your eyes. Stretch your legs.',
      ).join('\n'),
    );
    void inView(WidgetTester tester, Finder f, Size screen) {
      expect(f, findsOneWidget);
      final r = tester.getRect(f);
      expect(r.top >= 0 && r.bottom <= screen.height, isTrue, reason: '$r');
      expect(r.left >= 0 && r.right <= screen.width, isTrue, reason: '$r');
    }

    for (final (w, h, scale) in [
      (732.0, 360.0, 1.0),
      (915.0, 412.0, 1.0),
      (732.0, 360.0, 1.3),
      (360.0, 640.0, 1.0),
      (412.0, 915.0, 1.0),
      (360.0, 640.0, 1.3),
    ]) {
      testWidgets('${w.toInt()} x ${h.toInt()}, text x$scale', (tester) async {
        tester.view.devicePixelRatio = 2.625;
        tester.view.physicalSize = Size(w * 2.625, h * 2.625);
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final now = start.add(const Duration(seconds: 30));
        final bridge = FakeOverlayBridge((
          session: breaking(),
          settings: words,
          fullScreen: true,
        ));
        await pumpOverlay(tester, bridge, () => now);
        await tester.pump(const Duration(seconds: 2));
        expect(tester.takeException(), isNull);
        final screen = Size(w, h);
        final landscape = w > h;
        inView(tester, find.byType(SlideToEnd), screen);
        inView(tester, find.text('01:30'), screen);
        if (landscape) inView(tester, find.text('01:30 left'), screen);
        // The words scroll; everything else stays where it was.
        final scroller = find.byType(BreakWords);
        expect(scroller, findsOneWidget);
        final slider = tester.getRect(find.byType(SlideToEnd));
        await tester.drag(scroller, const Offset(0, -400));
        await tester.pump();
        expect(tester.getRect(find.byType(SlideToEnd)), slider);
        if (landscape) inView(tester, find.text('01:30 left'), screen);
      });
    }
  });
}
