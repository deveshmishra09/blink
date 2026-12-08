import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../vendor/liquid_glass/cookbook.dart';

/// Blink's own art for the welcome screen (lib/vendor/liquid_glass): a night
/// sky and a sage horizon glow painted in code, stickers drawn from Blink's
/// icons, words and mascot, Blink's wordmark, colours and copy. Nothing of
/// the original's artwork is used (its NOTICE asks for that).
const CookbookTheme blinkNight = CookbookTheme(
  id: 'blink',
  background: LayersBackground(nightSky, horizonGlow),
  wordmark: _wordmark,
  stickers: blinkStickers,
  returnMode: ReturnMode.vortex,
  releaseAt: 0.78,
  night: 1,
  lens: LensTuning(0.12, 0, 0.6),
  colors: CookbookColors(
    page: Color(0xFF060809),
    ink: Color(0xFFF4F4F3),
    hint: Color(0xC7F4F4F3),
    plus: Color(0xFFF4F4F3),
    // neutral, not the highlight: onboarding comes before one is chosen
    pillFrom: Color(0xFF2A2A2C),
    pillTo: Color(0xFFF4F4F3),
    pillText: Color(0xFF111113),
  ),
  darkStatusBarIcons: false,
  copy: CookbookCopy(
    hint: 'Swipe up to begin',
    headline: 'Give your eyes',
    struck: 'a strain',
    kept: 'a break',
    phrases: [
      'at a rhythm you choose',
      'counting only screen time',
      'before your eyes feel tired',
      'then out of your way',
    ],
    cta: 'Let’s go',
  ),
);

Widget _wordmark(double size) => SizedBox.square(
  dimension: size,
  child: Column(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      Text(
        'blink',
        style: TextStyle(
          fontFamily: 'Urbanist',
          fontSize: size * .3,
          height: 1,
          fontWeight: FontWeight.w600,
          letterSpacing: -size * .015,
          color: const Color(0xFFF4F4F3),
        ),
      ),
      SizedBox(height: size * .05),
      Text(
        'Breaks for your eyes, on your screen time',
        textAlign: TextAlign.center,
        style: TextStyle(
          fontFamily: 'Urbanist',
          fontSize: math.max(12, size * .06),
          fontWeight: FontWeight.w500,
          color: const Color(0xB3F4F4F3),
        ),
      ),
    ],
  ),
);

Future<ui.Image> _draw(Size size, void Function(Canvas canvas) paint) {
  final recorder = ui.PictureRecorder();
  paint(Canvas(recorder));
  return recorder.endRecording().toImage(
    size.width.round(),
    size.height.round(),
  );
}

/// The base: a deep graphite night, a faint band of light, and stars of
/// several sizes and brightnesses (the same sky every time).
Future<ui.Image> nightSky(Size px) => _draw(px, (canvas) {
  final rect = Offset.zero & px;
  canvas.drawRect(
    rect,
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF060809), Color(0xFF0B100E), Color(0xFF0E1512)],
      ).createShader(rect),
  );
  final band = Rect.fromCenter(
    center: Offset(px.width * .4, px.height * .32),
    width: px.width * 1.6,
    height: px.height * .22,
  );
  canvas
    ..save()
    ..translate(band.center.dx, band.center.dy)
    ..rotate(-.5)
    ..translate(-band.center.dx, -band.center.dy)
    ..drawOval(
      band,
      Paint()
        ..color = const Color(0x0FC9D8C2)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, px.width * .08),
    )
    ..restore();
  final r = math.Random(7);
  final unit = px.shortestSide / 400;
  final count = (px.width * px.height / 3800).round();
  for (var i = 0; i < count; i++) {
    final big = r.nextDouble() < .06;
    final radius =
        (big ? 1.1 + r.nextDouble() : .35 + r.nextDouble() * .6) * unit;
    final alpha = big ? .7 + r.nextDouble() * .3 : .2 + r.nextDouble() * .55;
    final warm = r.nextDouble() < .15;
    final c = Offset(r.nextDouble() * px.width, r.nextDouble() * px.height);
    canvas.drawCircle(
      c,
      radius,
      Paint()
        ..color = (warm ? const Color(0xFFF3E7CF) : const Color(0xFFE6F0E8))
            .withValues(alpha: alpha),
    );
    if (big) {
      canvas.drawCircle(
        c,
        radius * 4,
        Paint()
          ..color = const Color(0xFFE6F0E8).withValues(alpha: .08)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, radius * 2),
      );
    }
  }
});

/// The glow, added as light: sage rising from the horizon at the bottom.
Future<ui.Image> horizonGlow(Size px) => _draw(px, (canvas) {
  final rect = Offset.zero & px;
  canvas.drawRect(
    rect,
    Paint()
      ..shader = const RadialGradient(
        center: Alignment(0, 1.15),
        radius: .95,
        colors: [
          Color(0xAAA9C2A0),
          Color(0x4D6F9A86),
          Color(0x1A3E5A47),
          Color(0x00000000),
        ],
        stops: [0, .35, .65, 1],
      ).createShader(Rect.fromLTWH(0, 0, px.width, px.height * 1.1)),
  );
});

const double _sticker = 288;

/// Forty stickers in plume order, from fourteen designs: Blink's icons in
/// colour on white die-cut squircles, short words on white pills, and the
/// mascot on a white disc. The big slots (0, 3, 10, 15, 20) get the mascot
/// and the clearest icons.
Future<List<ui.Image>> blinkStickers() async {
  final mascot = await _mascot();
  Future<ui.Image> icon(IconData i, Color c) => _draw(
    const Size(_sticker, _sticker),
    (canvas) => _iconSticker(canvas, i, c),
  );
  Future<ui.Image> word(String w) => _draw(
    const Size(_sticker, _sticker),
    (canvas) => _wordSticker(canvas, w),
  );
  final designs = <ui.Image>[
    await _draw(
      const Size(_sticker, _sticker),
      (canvas) => _mascotSticker(canvas, mascot),
    ),
    await icon(Icons.visibility_rounded, const Color(0xFF4E8A5E)),
    await icon(Icons.dark_mode_rounded, const Color(0xFF5B67C9)),
    await icon(Icons.schedule_rounded, const Color(0xFFCB7A32)),
    await icon(Icons.wb_sunny_rounded, const Color(0xFFDDA21F)),
    await icon(Icons.water_drop_rounded, const Color(0xFF3C8DD6)),
    await icon(Icons.self_improvement_rounded, const Color(0xFF8E5CE2)),
    await icon(Icons.local_cafe_rounded, const Color(0xFF8A5A3B)),
    await icon(Icons.spa_rounded, const Color(0xFF2F9E7A)),
    await icon(Icons.snooze_rounded, const Color(0xFFC2577D)),
    await word('look away'),
    await word('20 s'),
    await word('stretch'),
    await word('breathe'),
  ];
  // Which design goes in each of the forty slots (big slots first).
  const order = [
    0, 10, 1, 2, 11, //
    3, 4, 5, 6, 7,
    12, 8, 9, 1, 4,
    13, 5, 2, 3, 0,
    6, 7, 8, 9, 10,
    1, 11, 2, 3, 12,
    4, 5, 13, 0, 6,
    7, 8, 9, 1, 2,
  ];
  return [for (final i in order) designs[i]];
}

Future<ui.Image> _mascot() async {
  final data = await rootBundle.load('assets/mascot/awake.png');
  final codec = await ui.instantiateImageCodec(
    data.buffer.asUint8List(),
    targetWidth: 256,
  );
  return (await codec.getNextFrame()).image;
}

void _shadowed(Canvas canvas, RRect shape) {
  canvas
    ..drawRRect(
      shape.shift(const Offset(0, 8)),
      Paint()
        ..color = const Color(0x66000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
    )
    ..drawRRect(shape, Paint()..color = const Color(0xFFFFFFFF));
}

void _iconSticker(Canvas canvas, IconData icon, Color color) {
  const m = _sticker * .14;
  final shape = RRect.fromRectAndRadius(
    const Rect.fromLTWH(m, m, _sticker - 2 * m, _sticker - 2 * m),
    const Radius.circular(_sticker * .2),
  );
  _shadowed(canvas, shape);
  final p = TextPainter(
    text: TextSpan(
      text: String.fromCharCode(icon.codePoint),
      style: TextStyle(
        fontFamily: icon.fontFamily,
        package: icon.fontPackage,
        fontSize: _sticker * .44,
        color: color,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  p.paint(canvas, Offset((_sticker - p.width) / 2, (_sticker - p.height) / 2));
}

void _wordSticker(Canvas canvas, String word) {
  final p = TextPainter(
    text: TextSpan(
      text: word,
      style: const TextStyle(
        fontFamily: 'Urbanist',
        fontSize: _sticker * .15,
        fontWeight: FontWeight.w700,
        color: Color(0xFF18181B),
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  final w = math.min(_sticker * .92, p.width + _sticker * .16);
  const h = _sticker * .3;
  final shape = RRect.fromRectAndRadius(
    Rect.fromCenter(
      center: const Offset(_sticker / 2, _sticker / 2),
      width: w,
      height: h,
    ),
    const Radius.circular(h / 2),
  );
  _shadowed(canvas, shape);
  p.paint(canvas, Offset((_sticker - p.width) / 2, (_sticker - p.height) / 2));
}

void _mascotSticker(Canvas canvas, ui.Image mascot) {
  const m = _sticker * .1;
  final disc = RRect.fromRectAndRadius(
    const Rect.fromLTWH(m, m, _sticker - 2 * m, _sticker - 2 * m),
    const Radius.circular(_sticker),
  );
  _shadowed(canvas, disc);
  const inset = _sticker * .2;
  canvas.drawImageRect(
    mascot,
    Rect.fromLTWH(0, 0, mascot.width.toDouble(), mascot.height.toDouble()),
    const Rect.fromLTWH(
      inset,
      inset,
      _sticker - 2 * inset,
      _sticker - 2 * inset,
    ),
    Paint()..filterQuality = FilterQuality.medium,
  );
}
