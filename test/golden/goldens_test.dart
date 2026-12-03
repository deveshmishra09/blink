// PRD Chapter 9 D09 and T4.11: screens in light and dark, the strip and
// the break card, rendered with the real Inter font. Platform-sensitive:
// generated and checked on macOS (`flutter test --tags golden
// --update-goldens`); Linux CI excludes the tag.
@Tags(['golden'])
library;

import 'package:blink/domain/settings.dart';
import 'package:blink/overlay_main.dart';
import 'package:blink/presentation/providers.dart';
import 'package:blink/presentation/settings/settings_screen.dart';
import 'package:blink/presentation/theme.dart';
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

Future<void> _settings(WidgetTester tester, Brightness b, String? tab) async {
  final bridge = FakeBridge();
  addTearDown(bridge.close);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [uiBridgeProvider.overrideWithValue(bridge)],
      retry: (_, _) => null,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: blinkTheme(Brightness.light),
        darkTheme: blinkTheme(Brightness.dark),
        themeMode: b == Brightness.dark ? ThemeMode.dark : ThemeMode.light,
        home: const SettingsScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
  if (tab != null) await openTab(tester, tab);
}

void main() {
  setUpAll(() async {
    final inter = FontLoader('Inter');
    for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
      inter.addFont(rootBundle.load('assets/fonts/Inter-$w.ttf'));
    }
    await inter.load();
    final icons = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await icons.load();
    final local = goldenFileComparator as LocalFileComparator;
    goldenFileComparator = _TolerantComparator(
      local.basedir.resolve('goldens_test.dart'),
    );
  });

  for (final b in Brightness.values) {
    final name = b.name;

    testWidgets('home $name', (tester) async {
      _brightness(tester, b);
      WidgetsApp.debugAllowBannerOverride = false;
      addTearDown(() => WidgetsApp.debugAllowBannerOverride = true);
      await pumpWith(tester, FakeBridge());
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/home_$name.png'),
      );
    });

    for (final tab in [null, 'Working Hours', 'Customization', 'System']) {
      final file = (tab ?? 'General').toLowerCase().replaceAll(' ', '_');
      testWidgets('settings $file $name', (tester) async {
        _phone(tester);
        await _settings(tester, b, tab);
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/settings_${file}_$name.png'),
        );
      });
    }
  }

  testWidgets('strip, three buttons', (tester) async {
    _phone(tester, width: 570, height: 80);
    final now = start.add(const Duration(seconds: 10));
    await tester.pumpWidget(
      OverlayApp(
        bridge: FakeOverlayBridge((
          session: strip(skip: true),
          settings: Settings.defaults,
          fullScreen: false,
        )),
        clock: () => now,
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await expectLater(
      find.byType(OverlayApp),
      matchesGoldenFile('goldens/strip_wide.png'),
    );
  });

  testWidgets('strip, narrow phone', (tester) async {
    _phone(tester, width: 380, height: 144);
    final now = start.add(const Duration(seconds: 75));
    await tester.pumpWidget(
      OverlayApp(
        bridge: FakeOverlayBridge((
          session: strip(skip: true),
          settings: Settings.defaults,
          fullScreen: false,
        )),
        clock: () => now,
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await expectLater(
      find.byType(OverlayApp),
      matchesGoldenFile('goldens/strip_narrow.png'),
    );
  });

  testWidgets('break card with backdrop', (tester) async {
    _phone(tester);
    final now = start.add(const Duration(seconds: 30));
    await tester.pumpWidget(
      OverlayApp(
        bridge: FakeOverlayBridge((
          session: breaking(),
          settings: Settings.defaults,
          fullScreen: true,
        )),
        clock: () => now,
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    await expectLater(
      find.byType(OverlayApp),
      matchesGoldenFile('goldens/break_card.png'),
    );
  });
}
