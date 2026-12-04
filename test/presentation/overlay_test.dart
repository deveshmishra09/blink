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
  // Real Geist metrics, so layout tests measure what users see.
  setUpAll(() async {
    final geist = FontLoader('Geist');
    for (final w in ['Light', 'Regular', 'Medium']) {
      geist.addFont(rootBundle.load('assets/fonts/Geist-$w.ttf'));
    }
    await geist.load();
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
    expect(find.text('Start your break when ready...'), findsOneWidget);
    expect(find.text('28m since last break'), findsOneWidget);
    expect(find.text('Start'), findsOneWidget);
    expect(find.text('Snooze'), findsOneWidget);
    expect(find.text('Skip'), findsOneWidget);

    now = start.add(const Duration(seconds: 75));
    await tester.pump(const Duration(milliseconds: 60));
    expect(find.text('Break starting in 45s...'), findsOneWidget);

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

  testWidgets('phone strip window fits the actions under the text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(370 * 3, 136 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final bridge = FakeOverlayBridge((
      session: strip(skip: true),
      settings: Settings.defaults,
      fullScreen: false,
    ));
    await pumpOverlay(tester, bridge, () => start);
    expect(tester.takeException(), isNull);
    final heading = tester.getTopLeft(
      find.text('Start your break when ready...'),
    );
    final button = tester.getTopLeft(find.text('Start'));
    expect(button.dy, greaterThan(heading.dy));
  });
}
