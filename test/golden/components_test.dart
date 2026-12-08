// T9.2: the v2-final component set in light and dark, with the real Urbanist
// font. Generated and checked on macOS (`flutter test --tags golden`).
@Tags(['golden'])
library;

import 'package:blink/presentation/theme.dart';
import 'package:blink/presentation/widgets/blink.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget _gallery() => Builder(
  builder: (context) {
    final t = context.tokens;
    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
              children: [
                Row(
                  children: [
                    const BlinkCircleButton(
                      icon: Icons.pause,
                      label: 'Disable',
                      onPressed: _noop,
                    ),
                    Expanded(
                      child: Text(
                        'Blink',
                        textAlign: TextAlign.center,
                        style: BlinkType.action.copyWith(color: t.text1),
                      ),
                    ),
                    const BlinkCircleButton(
                      icon: Icons.volume_up,
                      label: 'Sound',
                      onPressed: _noop,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text.rich(
                  const TextSpan(
                    text: 'Next break at ',
                    children: [TextSpan(text: '14:32')],
                  ),
                  textAlign: TextAlign.center,
                  style: BlinkType.title.copyWith(color: t.text1),
                ),
                const SizedBox(height: 10),
                BlinkCard(
                  child: SizedBox(
                    height: 240,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const BlinkArc(
                          fraction: 13.2 / 28,
                          value: '13:12',
                          caption: 'until your break',
                          size: 200,
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const BlinkCircleButton(
                              icon: Icons.remove,
                              label: 'Shorter',
                              size: 40,
                              onPressed: _noop,
                            ),
                            SizedBox(
                              width: 140,
                              child: Text(
                                'Every\n28 min',
                                textAlign: TextAlign.center,
                                style: BlinkType.body.copyWith(color: t.text2),
                              ),
                            ),
                            const BlinkCircleButton(
                              icon: Icons.add,
                              label: 'Longer',
                              size: 40,
                              onPressed: _noop,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                const BlinkActionPill(
                  label: 'Start break now',
                  icon: Icons.play_arrow,
                  onPressed: _noop,
                ),
                const SizedBox(height: 10),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 178 / 118,
                  children: [
                    BlinkBentoCard(
                      icon: Icons.power_settings_new,
                      title: 'Breaks',
                      subtitle: 'On · every 28 min',
                      highlighted: true,
                      trailing: BlinkToggle(
                        value: true,
                        onHighlight: true,
                        onChanged: (_) {},
                      ),
                    ),
                    BlinkBentoCard(
                      icon: Icons.schedule,
                      title: 'Working hours',
                      subtitle: 'Today 09:00–18:00',
                      trailing: BlinkToggle(value: false, onChanged: (_) {}),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                BlinkSegmented<int>(
                  options: const [(0, 'Popup break'), (1, 'Notification')],
                  value: 0,
                  onChanged: (_) {},
                ),
                const SizedBox(height: 10),
                const BlinkCard(
                  child: BlinkValueRow(
                    label: 'Break every',
                    value: '28',
                    unit: 'min',
                    onMinus: _noop,
                    onPlus: _noop,
                  ),
                ),
                const SizedBox(height: 10),
                BlinkList(
                  children: [
                    BlinkListRow(
                      icon: Icons.snooze,
                      title: 'Snooze',
                      subtitle: '3 min · no limit',
                      trailing: BlinkToggle(value: true, onChanged: (_) {}),
                    ),
                    const BlinkListRow(
                      icon: Icons.layers,
                      title: 'Permissions',
                      trailing: BlinkTag('1 needed', highlighted: false),
                    ),
                    const BlinkListRow(
                      title: 'About Blink',
                      subtitle: 'Import, export, logs, licences',
                      onTap: _noop,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                BlinkCard(
                  child: BlinkSlider(
                    value: .7,
                    onChanged: (_) {},
                    leading: Icon(Icons.brightness_low, color: t.text2),
                    trailing: Icon(Icons.brightness_high, color: t.text2),
                  ),
                ),
              ],
            ),
            Positioned(
              left: 16,
              right: 16,
              bottom: 20,
              child: BlinkTabBar(
                index: 0,
                onSelect: (_) {},
                tabs: const [
                  (icon: Icons.grid_view_rounded, label: 'Home'),
                  (icon: Icons.calendar_today, label: 'Schedule'),
                  (icon: Icons.brush, label: 'Look'),
                  (icon: Icons.settings, label: 'Settings'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  },
);

void _noop() {}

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
  });

  for (final b in Brightness.values) {
    testWidgets('components ${b.name}', (tester) async {
      tester.view.devicePixelRatio = 2.625;
      tester.view.physicalSize = const Size(412 * 2.625, 1300 * 2.625);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: blinkTheme(b),
          home: _gallery(),
        ),
      );
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/components_${b.name}.png'),
      );
    });
  }
}
