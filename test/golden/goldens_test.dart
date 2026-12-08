// PRD Chapter 9 D09 and T4.11: screens in light and dark, the strip and
// the break card, rendered with the real Urbanist font. Platform-sensitive:
// generated and checked on macOS (`flutter test --tags golden
// --update-goldens`); Linux CI excludes the tag.
@Tags(['golden'])
library;

import 'package:blink/domain/settings.dart';
import 'package:blink/domain/status.dart';
import 'package:blink/overlay_main.dart';
import 'package:blink/platform/overlay_bridge.dart';
import 'package:blink/presentation/about/developer_screen.dart';
import 'package:blink/presentation/app.dart';
import 'package:blink/presentation/edit.dart';
import 'package:blink/presentation/providers.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../presentation/fake_bridge.dart';
import '../presentation/overlay_test.dart'
    show FakeOverlayBridge, breaking, start, strip;

/// Accepts anti-aliasing noise up to 0.5 percent of pixels.
final class _TolerantComparator extends LocalFileComparator {
  _TolerantComparator(super.testFile);

  static const tolerance = 0.005;

  @override
  Future<bool> compare(Uint8List imageBytes, Uri golden) async {
    final result = await GoldenFileComparator.compareLists(
      imageBytes,
      await getGoldenBytes(golden),
    );
    if (result.passed || result.diffPercent <= tolerance) {
      result.dispose();
      return true;
    }
    final error = await generateFailureOutput(result, golden, basedir);
    result.dispose();
    throw FlutterError(error);
  }
}

void _phone(WidgetTester tester, {double width = 412, double height = 915}) {
  tester.view.devicePixelRatio = 2.625;
  tester.view.physicalSize = Size(width * 2.625, height * 2.625);
  addTearDown(tester.view.reset);
}

void _brightness(WidgetTester tester, Brightness b) {
  tester.platformDispatcher.platformBrightnessTestValue = b;
  addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
}

final DateTime _now = DateTime(2026, 8, 26, 14, 19, 48);

final Status _counting = Status(
  lines: const ['Next break in 13 minutes'],
  headline: 'Next break in 13 minutes',
  compactText: null,
  breaksEnabled: true,
  havingBreak: false,
  canStartBreakNow: true,
  nextBreakAt: DateTime(2026, 8, 26, 14, 33),
  breakFrequencySeconds: 28 * 60,
);

final Status _disabled = Status(
  lines: const ['Disabled for 39m'],
  headline: 'Disabled for 39m',
  compactText: null,
  breaksEnabled: false,
  havingBreak: false,
  canStartBreakNow: true,
  disabledUntil: DateTime(2026, 8, 26, 14, 58, 52),
);

/// The whole app at a fixed time, opened on [tab] (and [then] tapped).
Future<void> _app(
  WidgetTester tester,
  Brightness b, {
  Status? status,
  Settings saved = Settings.defaults,
  String? tab,
  String? then,
  List<String> path = const [],
  double width = 412,
  double height = 915,
}) async {
  _phone(tester, width: width, height: height);
  _brightness(tester, b);
  WidgetsApp.debugAllowBannerOverride = false;
  addTearDown(() => WidgetsApp.debugAllowBannerOverride = true);
  final bridge = FakeBridge(saved: saved, currentStatus: status ?? _counting);
  addTearDown(bridge.close);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        uiBridgeProvider.overrideWithValue(bridge),
        clockProvider.overrideWithValue(() => _now),
      ],
      retry: (_, _) => null,
      child: const BlinkApp(),
    ),
  );
  await tester.pumpAndSettle();
  if (tab != null) {
    await tester.tap(find.bySemanticsLabel(tab));
    await tester.pumpAndSettle();
  }
  if (then != null) {
    await tester.tap(find.bySemanticsLabel(RegExp('^$then')).first);
    await tester.pumpAndSettle();
  }
  // Rows further down a page: scroll each into view, then open it.
  for (final label in path) {
    final row = find.text(label);
    await reveal(tester, row);
    await tester.tap(row);
    await tester.pumpAndSettle();
  }
  // Decode bundled images (the developer avatar) before the snapshot.
  await tester.runAsync(() async {
    for (final e in find.byType(Image).evaluate()) {
      await precacheImage((e.widget as Image).image, e);
    }
    final ctx = find.byType(Scaffold).evaluate().last;
    await precacheImage(const AssetImage(developerAvatar), ctx);
  });
  await tester.pumpAndSettle();
}

Future<void> _overlay(
  WidgetTester tester,
  OverlayView view,
  DateTime now, {
  double width = 412,
  double height = 915,
}) async {
  _phone(tester, width: width, height: height);
  await tester.pumpWidget(
    OverlayApp(bridge: FakeOverlayBridge(view), clock: () => now),
  );
  await tester.pump();
  await tester.pump(const Duration(seconds: 2));
  // Delayed springs (the reminder's reveal) start on a timer: run them.
  await tester.pump(const Duration(seconds: 2));
}

void main() {
  setUpAll(() async {
    final font = FontLoader('Urbanist');
    for (final w in ['Light', 'Regular', 'Medium', 'SemiBold', 'Bold']) {
      font.addFont(rootBundle.load('assets/fonts/Urbanist-$w.ttf'));
    }
    await font.load();
    final icons = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await icons.load();
    final local = goldenFileComparator as LocalFileComparator;
    goldenFileComparator = _TolerantComparator(
      local.basedir.resolve('goldens_test.dart'),
    );
  });

  final hours = Settings.defaults.copyWith(workingHoursEnabled: true);
  final screens = <String, Future<void> Function(WidgetTester, Brightness)>{
    'home': _app,
    'home_disabled': (t, b) => _app(t, b, status: _disabled),
    'schedule': (t, b) => _app(t, b, saved: hours, tab: 'Schedule'),
    'day': (t, b) =>
        _app(t, b, saved: hours, tab: 'Schedule', then: 'Wednesday'),
    'look': (t, b) => _app(t, b, tab: 'Look'),
    'settings': (t, b) => _app(t, b, tab: 'Settings'),
    'permissions': (t, b) =>
        _app(t, b, tab: 'Settings', path: const ['Permissions']),
    'about': (t, b) => _app(t, b, tab: 'Settings', path: const ['About Blink']),
    'developer': (t, b) =>
        _app(t, b, tab: 'Settings', path: const ['About Blink', 'Developer']),
    'developer_land': (t, b) => _app(
      t,
      b,
      tab: 'Settings',
      path: const ['About Blink', 'Developer'],
      width: 915,
      height: 412,
    ),
  };
  for (final b in Brightness.values) {
    for (final e in screens.entries) {
      testWidgets('${e.key} ${b.name}', (tester) async {
        await e.value(tester, b);
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/${e.key}_${b.name}.png'),
        );
      });
    }
  }

  testWidgets('onboarding welcome', (tester) async {
    _phone(tester);
    WidgetsApp.debugAllowBannerOverride = false;
    addTearDown(() => WidgetsApp.debugAllowBannerOverride = true);
    final bridge = FakeBridge(initialized: false);
    addTearDown(bridge.close);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [uiBridgeProvider.overrideWithValue(bridge)],
        retry: (_, _) => null,
        child: const BlinkApp(),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/onboarding.png'),
    );
  });

  for (final (name, w, h) in [
    ('onboarding_rhythm', 412.0, 915.0),
    ('onboarding_rhythm_land', 915.0, 412.0),
  ]) {
    testWidgets(name, (tester) async {
      _phone(tester, width: w, height: h);
      WidgetsApp.debugAllowBannerOverride = false;
      addTearDown(() => WidgetsApp.debugAllowBannerOverride = true);
      final bridge = FakeBridge(initialized: false);
      addTearDown(bridge.close);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [uiBridgeProvider.overrideWithValue(bridge)],
          retry: (_, _) => null,
          child: const BlinkApp(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Get started'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mixed'));
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/$name.png'),
      );
    });
  }

  testWidgets('strip, grace', (tester) async {
    await _overlay(
      tester,
      (
        session: strip(skip: true),
        settings: Settings.defaults,
        fullScreen: false,
      ),
      start.add(const Duration(seconds: 10)),
      width: 392,
      height: 214,
    );
    await expectLater(
      find.byType(OverlayApp),
      matchesGoldenFile('goldens/strip_grace.png'),
    );
  });

  testWidgets('strip, countdown', (tester) async {
    await _overlay(
      tester,
      (
        session: strip(skip: true),
        settings: Settings.defaults,
        fullScreen: false,
      ),
      start.add(const Duration(seconds: 75)),
      width: 392,
      height: 214,
    );
    await expectLater(
      find.byType(OverlayApp),
      matchesGoldenFile('goldens/strip_countdown.png'),
    );
  });

  testWidgets('break, full screen', (tester) async {
    await _overlay(tester, (
      session: breaking(),
      settings: Settings.defaults,
      fullScreen: true,
    ), start.add(const Duration(seconds: 30)));
    await expectLater(
      find.byType(OverlayApp),
      matchesGoldenFile('goldens/break_full.png'),
    );
  });

  testWidgets('break, card mode', (tester) async {
    await _overlay(
      tester,
      (session: breaking(), settings: Settings.defaults, fullScreen: false),
      start.add(const Duration(seconds: 30)),
      height: 300,
    );
    await expectLater(
      find.byType(OverlayApp),
      matchesGoldenFile('goldens/break_card.png'),
    );
  });
}
