import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../providers.dart';
import '../theme.dart';
import '../widgets/blink.dart';
import '../widgets/mascot.dart';
import '../widgets/toast.dart';

/// Blink's home-screen widgets, as the launcher knows them (Widgets.kt).
enum HomeWidget {
  next('NEXT', 'Next break', '2×2'),
  mascot('MASCOT', 'Blink', '2×2'),
  bar('BAR', 'Quick bar', '4×1'),
  quiet('QUIET', 'Quiet', '2×2'),
  toggle('TOGGLE', 'On or off', '1×1'),
  day('DAY', 'Today', '4×1');

  const HomeWidget(this.wire, this.label, this.size);
  final String wire;
  final String label;
  final String size;
}

/// Shows every widget; the one tapped goes to the launcher, which asks the
/// user to confirm and place it. Returns the widget asked for, or null.
Future<HomeWidget?> showWidgetSheet(BuildContext context, WidgetRef ref) async {
  final bridge = ref.read(uiBridgeProvider);
  if (!await bridge.canPinWidgets()) {
    if (context.mounted) {
      BlinkToast.info(
        context,
        'Add it from your home screen',
        'Touch and hold it, then Widgets › Blink',
      );
    }
    return null;
  }
  if (!context.mounted) return null;
  final placed = await bridge.placedWidgets();
  if (!context.mounted) return null;
  final picked = await showBlinkSheet<HomeWidget>(
    context,
    title: 'Add a widget',
    message: 'Your next break at a glance, and control in one tap.',
    centerTitle: true,
    builder: (context) => _WidgetGrid(
      placed: {
        for (final w in HomeWidget.values)
          if (placed.contains(w.wire)) w,
      },
      onPick: (w) => Navigator.of(context).pop(w),
    ),
  );
  if (picked == null) return null;
  int count(List<String> l) => l.where((k) => k == picked.wire).length;
  final before = count(placed);
  // The launcher's dialog covers Blink; it is answered when Blink resumes.
  final resumed = Completer<void>();
  final listener = AppLifecycleListener(
    onResume: () {
      if (!resumed.isCompleted) resumed.complete();
    },
  );
  final asked = await bridge.pinWidget(picked.wire);
  if (!asked && context.mounted) {
    BlinkToast.warning(
      context,
      'The launcher said no',
      'Touch and hold your home screen, then Widgets',
    );
    listener.dispose();
    return null;
  }
  try {
    await resumed.future.timeout(const Duration(minutes: 2));
  } on TimeoutException {
    return picked;
  } finally {
    listener.dispose();
  }
  // Launchers place the widget a moment after their dialog closes.
  await Future<void>.delayed(const Duration(milliseconds: 600));
  if (count(await bridge.placedWidgets()) > before && context.mounted) {
    BlinkToast.success(
      context,
      'Widget added',
      '${picked.label} is on your home screen',
    );
  }
  return picked;
}

class _WidgetGrid extends StatelessWidget {
  const _WidgetGrid({required this.placed, required this.onPick});

  final Set<HomeWidget> placed;
  final ValueChanged<HomeWidget> onPick;

  @override
  Widget build(BuildContext context) {
    Widget tile(HomeWidget w, {double aspect = 1}) => _Tile(
      widget: w,
      aspect: aspect,
      placed: placed.contains(w),
      onTap: () => onPick(w),
    );
    const gap = SizedBox(width: 10, height: 12);
    // Landscape: three across, so the sheet stays short.
    final wide = MediaQuery.sizeOf(context).width > 600;
    if (wide) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(child: tile(HomeWidget.next)),
              gap,
              Expanded(child: tile(HomeWidget.mascot)),
              gap,
              Expanded(child: tile(HomeWidget.quiet)),
            ],
          ),
          gap,
          tile(HomeWidget.bar, aspect: 4.6),
          gap,
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(flex: 3, child: tile(HomeWidget.day, aspect: 3.6)),
              gap,
              Expanded(child: tile(HomeWidget.toggle)),
            ],
          ),
        ],
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: tile(HomeWidget.next)),
            gap,
            Expanded(child: tile(HomeWidget.mascot)),
          ],
        ),
        gap,
        tile(HomeWidget.bar, aspect: 4.6),
        gap,
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(child: tile(HomeWidget.quiet)),
            gap,
            Expanded(
              child: Align(
                alignment: Alignment.bottomLeft,
                child: FractionallySizedBox(
                  widthFactor: .5,
                  child: tile(HomeWidget.toggle),
                ),
              ),
            ),
          ],
        ),
        gap,
        tile(HomeWidget.day, aspect: 4.6),
      ],
    );
  }
}

/// One widget's preview, its name and size; already placed ones say so.
class _Tile extends StatelessWidget {
  const _Tile({
    required this.widget,
    required this.aspect,
    required this.placed,
    required this.onTap,
  });

  final HomeWidget widget;
  final double aspect;
  final bool placed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return BlinkPressable(
      onTap: onTap,
      semanticLabel: 'Add ${widget.label}, ${widget.size}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          AspectRatio(
            aspectRatio: aspect,
            child: ExcludeSemantics(child: WidgetPreview(widget)),
          ),
          const SizedBox(height: 6),
          Text(
            widget.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: BlinkType.label.copyWith(color: t.text1, fontSize: 13),
          ),
          Text(
            placed ? '${widget.size} · added' : widget.size,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: BlinkType.caption.copyWith(color: t.text2),
          ),
        ],
      ),
    );
  }
}

/// A still of each widget in Blink's colours, as the launcher shows it.
class WidgetPreview extends StatelessWidget {
  const WidgetPreview(this.widget, {super.key});

  final HomeWidget widget;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final round = switch (widget) {
      HomeWidget.bar || HomeWidget.day => 999.0,
      HomeWidget.toggle => 22.0,
      _ => 24.0,
    };
    final toggle = widget == HomeWidget.toggle;
    Widget text(String s, double size, {Color? color, FontWeight? w}) => Text(
      s,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontSize: size,
        fontWeight: w ?? FontWeight.w500,
        color: color ?? t.text1,
        height: 1.15,
      ),
    );
    Widget dot(double d, Color c, IconData i, Color fg) => Container(
      width: d,
      height: d,
      decoration: BoxDecoration(color: c, shape: BoxShape.circle),
      child: Icon(i, size: d * .45, color: fg),
    );
    final child = switch (widget) {
      HomeWidget.next => Stack(
        alignment: Alignment.center,
        children: [
          FractionallySizedBox(
            widthFactor: .74,
            heightFactor: .74,
            child: CustomPaint(
              painter: _Arc(fraction: .4, track: t.muted, color: t.highlight),
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              text('12', 26, w: FontWeight.w300),
              text('min to break', 8, color: t.text2),
            ],
          ),
        ],
      ),
      HomeWidget.mascot => Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Flexible(child: BlinkMascot(pose: MascotPose.awake, size: 64)),
          text('Next at 14:32', 11),
          text('Tap me for a break', 8, color: t.text2),
        ],
      ),
      HomeWidget.bar => Padding(
        padding: const EdgeInsets.only(left: 16, right: 6),
        child: Row(
          children: [
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  text('Next break in 12 min', 12),
                  text('Every 20 min · 20 s', 9, color: t.text2),
                ],
              ),
            ),
            dot(30, t.muted, Icons.pause_rounded, t.text1),
            const SizedBox(width: 6),
            dot(40, t.highlight, Icons.play_arrow_rounded, t.onHighlight),
          ],
        ),
      ),
      HomeWidget.quiet => Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                dot(24, t.muted, Icons.dark_mode_rounded, t.text1),
                const SizedBox(width: 6),
                text('Quiet', 12),
              ],
            ),
            const Spacer(),
            Row(
              children: [
                for (final (v, hi) in [
                  ('30', false),
                  ('1h', false),
                  ('☾', true),
                ])
                  Expanded(
                    child: Container(
                      height: 34,
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: hi ? t.highlight : t.muted,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: hi
                          ? Icon(
                              Icons.dark_mode_rounded,
                              size: 14,
                              color: t.onHighlight,
                            )
                          : text(v, 11),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
      HomeWidget.toggle => Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.power_settings_new_rounded,
            size: 20,
            color: t.onHighlight,
          ),
          text('12 min', 9, color: t.onHighlight),
        ],
      ),
      HomeWidget.day => Padding(
        padding: const EdgeInsets.only(left: 16, right: 6),
        child: Row(
          children: [
            Icon(Icons.schedule_rounded, size: 16, color: t.text1),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  text('Breaks until 21:00', 12),
                  text('Working hours · Tuesday', 9, color: t.text2),
                ],
              ),
            ),
            Container(
              height: 30,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: t.solid,
                borderRadius: BorderRadius.circular(99),
              ),
              child: text('Off today', 10, color: t.onSolid),
            ),
          ],
        ),
      ),
    };
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: toggle ? t.highlight : t.card,
        borderRadius: BorderRadius.circular(round),
        border: Border.all(color: t.border, width: context.hairline),
      ),
      child: child,
    );
  }
}

/// The widget's 270° arc, counted share in the Highlight colour.
class _Arc extends CustomPainter {
  const _Arc({
    required this.fraction,
    required this.track,
    required this.color,
  });

  final double fraction;
  final Color track;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.shortestSide * 9 / 132;
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    final box = (Offset.zero & size).deflate(stroke / 2);
    const start = 135 * 3.14159265 / 180;
    const sweep = 270 * 3.14159265 / 180;
    canvas.drawArc(box, start, sweep, false, p..color = track);
    canvas.drawArc(box, start, sweep * fraction, false, p..color = color);
  }

  @override
  bool shouldRepaint(_Arc old) =>
      old.fraction != fraction || old.track != track || old.color != color;
}
