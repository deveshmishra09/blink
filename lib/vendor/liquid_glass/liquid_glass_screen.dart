import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'cookbook.dart';
import 'orb_field.dart';

// the rotating third line
const _holdMs = 1950;
const _outMs = 400;
const _gapMs = 460;
const _inMs = 560;

/// How far out of focus an expo-blur intensity reads, as a Gaussian sigma.
const _sigmaPerIntensity = 0.3;

/// interpolate(v, [a, b], [c, d], CLAMP)
double _interp(double v, double a, double b, double c, double d) {
  final t = ((v - a) / (b - a)).clamp(0.0, 1.0);
  return c + (d - c) * t;
}

/// Reanimated's interpolateColor in RGB with gamma 2.2.
Color _interpColor(double t, Color from, Color to) {
  final u = t.clamp(0.0, 1.0);
  double ch(double a, double b) => math
      .pow(math.pow(a, 2.2) * (1 - u) + math.pow(b, 2.2) * u, 1 / 2.2)
      .toDouble();
  return Color.from(
    alpha: from.a + (to.a - from.a) * u,
    red: ch(from.r, to.r),
    green: ch(from.g, to.g),
    blue: ch(from.b, to.b),
  );
}

/// A damped spring on one value: Reanimated's { damping, stiffness, mass } with a release velocity.
class _Spring {
  _Spring(this.damping, this.stiffness, this.mass);

  final double damping, stiffness, mass;
  bool active = false;
  double target = 0;

  /// Advances (x, v) by dt seconds in small sub-steps.
  (double, double) step(double x, double v, double dt) {
    var px = x, pv = v, left = dt;
    while (left > 0) {
      final h = math.min(left, 1 / 480);
      final a = (-stiffness * (px - target) - damping * pv) / mass;
      pv += a * h;
      px += pv * h;
      left -= h;
    }
    if ((px - target).abs() < 1e-4 && pv.abs() < 1e-3) {
      active = false;
      return (target, 0);
    }
    return (px, pv);
  }
}

/// Everything that moves, advanced once per frame (the original's two useFrameCallbacks and its shared values).
/// Geometry is authored against a 402 × 874 pt reference. The original scales x and y apart (sx = width / 402,
/// sy = height / 874), which on a phone in portrait is one scale; here one uniform scale u fits the reference into any
/// window (min of the two), so in landscape, on a tablet or on a desktop the sphere, the plume and the copy keep their
/// proportions. Positions given as shares of the height stay shares of the height. Text, the "+" button and the pill
/// use [ut], which never drops below 75 % of the reference, so they stay legible and tappable on a short landscape
/// window; the gate dome keeps the original's width-based size but never rises above 60 % of the window. On a phone in
/// portrait all of this equals the original. Units are logical pixels.
class _GlassEngine {
  _GlassEngine(
    this.width,
    this.height,
    this.theme,
    bool reduceMotion,
    bool open,
  ) : u = math.min(width / 402, height / 874),
      wide = width > height * 1.2,
      p = open ? 1 : 0 {
    ut = math.max(u, 0.75);
    // Blink: a wide window (a phone on its side) splits the page: the sphere and its plume on the left, the words
    // and the action on the right, and a smaller gate dome.
    r0 = wide ? 0.42 * height : math.min(245 * width / 402, 0.6 * height);
    r1 = 44 * ut;
    rf = 32 * ut;
    // a wide window shows only the dome's top edge: its centre sits below the page
    cy0 = wide ? height + r0 * 0.6 : height;
    cy1 = wide ? 0.58 * height : 0.469 * height;
    // a wide window starts centred and moves the sphere left as it rises, making room for the words on the right
    cxGate = width / 2;
    cxOpen = wide ? width * 0.3 : width / 2;
    // the plume's unit: in a wide window sized from the height, so stickers stay readable
    pu = wide ? math.max(u, height / 620) : u;
    travel = cy0 - cy1;
    prevCy = cy0;
    // a small bounce on landing; none when the system asks for less motion
    _pSpring = reduceMotion ? _Spring(30, 160, 1) : _Spring(15, 120, 1.05);
    _xSpring = reduceMotion ? _Spring(30, 160, 1) : _Spring(15, 120, 1.05);
    // a wide window's sideways move, after the rise: settles in about half a second, no bounce
    _sSpring = _Spring(26, 170, 1);
    shift = open && wide ? 1 : 0;
    // the plume runs in reference points, so stickers, forces and the plume's reach scale with the sphere
    orbs = OrbField(
      width / pu,
      height / pu,
      theme.returnMode,
      cxGate / pu,
      reach: wide ? math.min(1.0, (cy1 / pu - 40) / 620) : 1,
    );
  }

  final double width, height, u;

  /// Wider than tall (Blink): see the constructor.
  final bool wide;
  final CookbookTheme theme;
  late final double ut, pu, r0, r1, rf, cy0, cy1, cxGate, cxOpen, travel;
  late final _Spring _pSpring, _xSpring, _sSpring;

  /// A wide window: 0 = sphere and plume centred, 1 = moved left for the words. Runs after the rise, never with it.
  double shift = 0;
  double _sV = 0;

  /// Moves the sphere and plume to the open side, or back to the centre.
  void slide(bool open) {
    _sSpring.target = open && wide ? 1 : 0;
    _sSpring.active = true;
  }

  /// How far the plume is drawn off its centred place.
  double get plumeDx => cx - cxGate;
  late final OrbField orbs;

  double p; // 0 = gate, 1 = open (past 1: thrown above it)
  double _pV = 0, cxOff = 0, _cxV = 0, _p0 = 0, _cx0 = 0;
  int _settled = 0;
  int mode = Mode.idle;
  double feed = 0;

  // motion → light
  double glow = 0, dirX = 0, dirY = -1, sloshX = 0, sloshY = 0;
  late double prevCy;
  double _prevCx = 0, _prevV = 0, _fvx = 0, _fvy = 0;
  double touchX = 0, touchY = 0;
  bool touchOn = false;
  double _windX = 0, _windY = 0;
  int _warm = 0;

  double get cy => cy0 + (cy1 - cy0) * p;

  /// The sphere's centre line: the gate's place, moved toward the open one by [shift] (the same in portrait).
  double get cx => cxGate + (cxOpen - cxGate) * shift;

  /// The open copy's top: the original's place, or a wide window's column, centred with the action under it.
  double get openTop => wide
      ? math.max(16.0, (height - (76 + 38) * ut - 28 - 58.7 * ut) / 2)
      : 0.6163 * height;
  double get sphereX => cx + cxOff;
  double get radius {
    if (p <= 1) return r0 + (r1 - r0) * p;
    final up = (p - 1) * travel;
    return rf + (r1 - rf) * math.exp(-up / (40 * u));
  }

  /// One frame; [onShown] starts the open-state copy's timing animation toward 1 or 0.
  void step(double frameMs, void Function(bool up) onShown) {
    if (_pSpring.active) {
      final (x, v) = _pSpring.step(p, _pV, frameMs / 1000);
      p = x;
      _pV = v;
    }
    if (_xSpring.active) {
      final (x, v) = _xSpring.step(cxOff, _cxV, frameMs / 1000);
      cxOff = x;
      _cxV = v;
    }
    if (_sSpring.active) {
      final (x, v) = _sSpring.step(shift, _sV, frameMs / 1000);
      shift = x;
      _sV = v;
    }
    _sphere(frameMs, onShown);
    final swallowed = orbs.step(
      frameMs / 1000,
      mode,
      cy1 / pu,
      touchOn,
      (touchX - plumeDx) / pu,
      touchY / pu,
      _windX / pu,
      _windY / pu,
    );
    final dt = math.min(0.05, frameMs / 1000);
    if (swallowed > 0) feed = math.min(1, feed + swallowed * 0.16);
    feed *= math.pow(0.08, dt);
  }

  void _sphere(double frameMs, void Function(bool up) onShown) {
    final dt = math.max(1, frameMs) / 1000;
    // the first frames land while the screen is still settling its geometry, and a jump there would read as a shove
    if (_warm < 4) {
      _warm += 1;
      prevCy = cy;
      _prevCx = cxOff;
      return;
    }
    final orbVy = (cy - prevCy) / dt;
    final orbVx = (cxOff - _prevCx) / dt;
    prevCy = cy;
    _prevCx = cxOff;
    final orbA = (orbVy - _prevV) / dt;
    _prevV = orbVy;

    // where the sphere is decides the page: landing is decided by position, and waits for the finger to lift
    final cur = p;
    if (cur > 0.97 && _settled == 0 && !touchOn) {
      _settled = 1;
      if (mode != Mode.emit) mode = Mode.emit;
      onShown(true);
    } else if (cur < 0.80 && _settled == 1) {
      _settled = 0;
      onShown(false);
    }
    if (cur < theme.releaseAt && mode == Mode.emit) mode = Mode.leave;
    if (cur <= 0.02 && mode == Mode.leave) mode = Mode.idle;

    // motion → the caustic: the light answers force, not speed
    final mx = _fvx + (touchOn ? 0 : orbVx);
    final my = orbVy + _fvy * 0.7;
    final sp = math.sqrt(mx * mx + my * my);
    double target;
    if (touchOn) {
      target = math.min(1, sp / 430);
      if (sp > 45) {
        // the light gathers at the top of the glass; a sideways shove only tilts it (~25°), and it drops to the
        // bottom only when pulled straight down
        final tx = (mx / sp) * 0.42;
        final ty = (my / sp > 0.55 ? 1 : -1) * math.sqrt(1 - tx * tx);
        dirX += (tx - dirX) * 0.16;
        dirY += (ty - dirY) * 0.16;
      }
    } else {
      final slowing = orbVy * orbA < 0 ? orbA.abs() : 0.0;
      target = math.min(1, slowing / 12000);
      if (target > 0.05) {
        dirX += (0 - dirX) * 0.2;
        dirY += (-1 - dirY) * 0.2;
      }
    }
    glow += (target - glow) * (target > glow ? 0.22 : 0.12);

    // the liquid inside follows the actual motion, a beat behind
    sloshX += ((mx / 430).clamp(-1.0, 1.0) - sloshX) * 0.12;
    sloshY += ((my / 430).clamp(-1.0, 1.0) - sloshY) * 0.12;

    final decay = math.pow(0.02, dt);
    _fvx *= decay;
    _fvy *= decay;
    _windX *= 0.85;
    _windY *= 0.85;
  }

  // ── the pan gesture (activeOffset ±6) ──
  void begin(Offset at) {
    touchOn = true;
    touchX = at.dx;
    touchY = at.dy;
  }

  void start() {
    _pSpring.active = false;
    _xSpring.active = false;
    _p0 = p;
    _cx0 = cxOff;
  }

  void update(Offset at, Offset translation, Offset velocity) {
    touchX = at.dx;
    touchY = at.dy;
    _fvx = velocity.dx;
    _fvy = velocity.dy;
    _windX = velocity.dx / 60;
    _windY = velocity.dy / 60;
    final raw = _p0 - translation.dy / travel;
    p = raw < 0
        ? raw * 0.25
        : raw > 1
        ? 1 + (raw - 1) * 0.25
        : raw;
    // sideways it follows the finger too, on a soft leash
    final lim = 150 * ut;
    cxOff = lim * _tanh((_cx0 + translation.dx) / lim);
  }

  void end(Offset velocity) {
    final v = -velocity.dy / travel;
    _pSpring.target = p + v * 0.18 > 0.5 ? 1 : 0;
    _pV = v;
    _pSpring.active = true;
    _xSpring.target = 0;
    _cxV = velocity.dx;
    _xSpring.active = true;
  }

  void finish() => touchOn = false;

  /// The lens uniforms after the engine's u_size: centre as a share of the window, radius and slosh as shares of its
  /// width, so the shader works at the backdrop's own resolution.
  void lens(ui.FragmentShader shader) {
    final r = radius;
    final l = theme.lens;
    shader
      ..setFloat(2, sphereX / width)
      ..setFloat(3, cy / height)
      ..setFloat(4, r / width)
      // the small button is a thicker lens than the great dome
      ..setFloat(5, _interp(r, r1, r0, 0.62, 0.42))
      ..setFloat(6, _interp(r, r1, r0, 0.42, 0.25))
      ..setFloat(
        7,
        _interp(r, r1, r0 * l.domeAt, l.buttonDispersion, l.domeDispersion),
      )
      ..setFloat(8, sloshX * r * 0.10 / width)
      ..setFloat(9, sloshY * r * 0.10 / width);
  }

  void glass(ui.FragmentShader shader) {
    final n = math.max(1e-4, math.sqrt(dirX * dirX + dirY * dirY));
    final r = radius;
    shader
      ..setFloat(0, sphereX)
      ..setFloat(1, cy)
      ..setFloat(2, r)
      ..setFloat(3, glow)
      ..setFloat(4, dirX / n)
      ..setFloat(5, dirY / n)
      ..setFloat(6, _interp(r, r1 * 1.05, r1 * 1.7, 1, 0))
      // the caustic belongs to the big glass; none once it is down to half size
      ..setFloat(7, _interp(r, r0 * 100 / 245, r0 * 190 / 245, 0, 1))
      ..setFloat(8, theme.night);
  }
}

double _tanh(double x) {
  final e = math.exp(2 * x);
  return (e - 1) / (e + 1);
}

/// Vendored from carryover-flutter's liquid_glass (a port of Appllama's liquid-glass-screens, GPL-3.0, see LICENSE
/// and NOTICE.md); Blink's changes are listed in README.md.
///
/// The liquid-glass welcome screen (liquid-glass-screen.tsx). One gesture scrubs the whole page: a great glass dome
/// sits on the bottom edge; swiping up carries it toward the middle, shrinking as it climbs until it is a "+" button.
/// When it lands, the stickers surface through its glass and settle into a plume, and the copy and call to action come
/// in. Dragging it back down grows it again and takes the plume away.
class LiquidGlassScreen extends StatefulWidget {
  const LiquidGlassScreen({
    super.key,
    required this.theme,
    this.open = false,
    this.onPrimaryPress,
  });

  final CookbookTheme theme;

  /// Start with the sphere already up and the plume out.
  final bool open;
  final VoidCallback? onPrimaryPress;

  @override
  State<LiquidGlassScreen> createState() => _LiquidGlassScreenState();
}

class _LiquidGlassScreenState extends State<LiquidGlassScreen>
    with TickerProviderStateMixin {
  _GlassEngine? _engine;
  final _frame = ValueNotifier<int>(0);
  late final Ticker _ticker;
  bool _pendingShow = false;
  Duration _last = Duration.zero;

  late final _shown = AnimationController(vsync: this);
  late final _thirdFade = AnimationController(vsync: this);
  late final _thirdSoft = AnimationController.unbounded(vsync: this, value: 14);
  late final _wipe = AnimationController(vsync: this, value: 1);
  int _phrase = 0;
  bool _live = false;
  int _cycle = 0;

  ui.FragmentShader? _lensShader;
  ui.FragmentShader? _glassShader;
  List<ui.Image?> _stickers = List.filled(40, null);
  ui.Image? _base, _glow;

  // the pan gesture
  final _tracker = VelocityTracker.withKind(PointerDeviceKind.touch);
  int? _pointer;
  Offset _down = Offset.zero;
  bool _started = false;

  CookbookTheme get theme => widget.theme;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_tick)..start();
    _shown.addListener(_onShown);
    _load();
  }

  Future<void> _load() async {
    // Blink: the shaders are the app's own assets; stickers and backdrop are made by the host.
    final lens = await ui.FragmentProgram.fromAsset('shaders/lens.frag');
    final glass = await ui.FragmentProgram.fromAsset('shaders/glass.frag');
    final stickers = await theme.stickers();
    if (!mounted) return;
    final view = View.of(context);
    final pixels = view.physicalSize.isEmpty
        ? const Size(1080, 2400)
        : view.physicalSize;
    final layers = Size(
      math.min(pixels.width, pixels.height),
      math.max(pixels.width, pixels.height),
    );
    final base = await theme.background.base(layers);
    final glow = await theme.background.glow(layers);
    if (!mounted) return;
    setState(() {
      _lensShader = lens.fragmentShader();
      _glassShader = glass.fragmentShader();
      _stickers = stickers;
      _base = base;
      _glow = glow;
    });
  }

  void _tick(Duration now) {
    final engine = _engine;
    final ms = _last == Duration.zero
        ? 16.0
        : (now - _last).inMicroseconds / 1000;
    _last = now;
    if (engine == null) return;
    engine.step(ms, (up) {
      if (up) {
        // a wide window first moves the sphere aside; the words follow once it is nearly there
        engine.slide(true);
        _pendingShow = true;
      } else {
        _pendingShow = false;
        engine.slide(false);
        _shown.animateTo(
          0,
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOutQuad,
        );
      }
    });
    if (_pendingShow && (!engine.wide || engine.shift > 0.8)) {
      _pendingShow = false;
      _shown.animateTo(
        1,
        duration: const Duration(milliseconds: 520),
        curve: const Cubic(0.23, 1, 0.32, 1),
      );
    }
    _frame.value++;
  }

  /// The rotating third line only runs while the open state is up.
  void _onShown() {
    final live = _shown.value > 0.5;
    if (live == _live) return;
    _live = live;
    _cycle++;
    if (live) {
      _runThirdLine(_cycle);
    } else {
      _thirdFade.value = 0;
    }
  }

  Future<void> _runThirdLine(int cycle) async {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    bool alive() => mounted && cycle == _cycle;
    while (alive()) {
      // in: a positional blur wipe, left to right
      _thirdSoft.value = 0;
      _thirdFade.value = 1;
      if (reduceMotion) {
        _wipe.value = 1;
      } else {
        _wipe.value = 0;
        _wipe.animateTo(
          1,
          duration: const Duration(milliseconds: _inMs),
          curve: const Cubic(0.16, 0.42, 0.40, 1),
        );
      }
      await Future<void>.delayed(const Duration(milliseconds: _holdMs + _inMs));
      if (!alive()) return;
      // out: it goes soft where it stands, no travel; the blur leads, the opacity follows
      _thirdSoft.animateTo(
        19,
        duration: const Duration(milliseconds: _outMs),
        curve: Curves.easeOutQuad,
      );
      await _thirdFade
          .animateTo(
            0,
            duration: const Duration(milliseconds: _outMs),
            curve: Curves.easeInQuad,
          )
          .orCancel
          .catchError((_) {});
      if (!alive()) return;
      setState(() => _phrase = (_phrase + 1) % theme.copy.phrases.length);
      await Future<void>.delayed(const Duration(milliseconds: _gapMs));
    }
  }

  @override
  void dispose() {
    _cycle++;
    _ticker.dispose();
    _shown.dispose();
    _thirdFade.dispose();
    _thirdSoft.dispose();
    _wipe.dispose();
    _frame.dispose();
    super.dispose();
  }

  void _onPointerDown(PointerDownEvent e) {
    if (_pointer != null) return;
    _pointer = e.pointer;
    _down = e.localPosition;
    _started = false;
    _tracker.addPosition(e.timeStamp, e.localPosition);
    _engine?.begin(e.localPosition);
  }

  void _onPointerMove(PointerMoveEvent e) {
    if (e.pointer != _pointer) return;
    _tracker.addPosition(e.timeStamp, e.localPosition);
    final total = e.localPosition - _down;
    if (!_started && (total.dx.abs() > 6 || total.dy.abs() > 6)) {
      _started = true;
      _engine?.start();
    }
    if (_started) {
      _engine?.update(
        e.localPosition,
        total,
        _tracker.getVelocity().pixelsPerSecond,
      );
    }
  }

  void _onPointerEnd(PointerEvent e, {required bool up}) {
    if (e.pointer != _pointer) return;
    if (up && _started) _engine?.end(_tracker.getVelocity().pixelsPerSecond);
    _engine?.finish();
    _pointer = null;
  }

  void _press() => widget.onPrimaryPress?.call();

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: theme.darkStatusBarIcons
          ? SystemUiOverlayStyle.dark
          : SystemUiOverlayStyle.light,
      child: ColoredBox(
        color: theme.colors.page,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final w = constraints.maxWidth, h = constraints.maxHeight;
            var engine = _engine;
            if (engine == null || engine.width != w || engine.height != h) {
              engine = _engine = _GlassEngine(
                w,
                h,
                theme,
                reduceMotion,
                widget.open,
              );
            }
            return Listener(
              behavior: HitTestBehavior.opaque,
              onPointerDown: _onPointerDown,
              onPointerMove: _onPointerMove,
              onPointerUp: (e) => _onPointerEnd(e, up: true),
              onPointerCancel: (e) => _onPointerEnd(e, up: false),
              child: Stack(
                children: [
                  // ── the scene and the stickers ──
                  Positioned.fill(child: _background(engine)),
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _OrbPainter(engine, _stickers, _frame),
                    ),
                  ),
                  // ── the lens bends everything above drawn so far ──
                  if (_lensShader != null &&
                      ui.ImageFilter.isShaderFilterSupported)
                    Positioned.fill(
                      child: ValueListenableBuilder<int>(
                        valueListenable: _frame,
                        builder: (context, _, _) {
                          engine!.lens(_lensShader!);
                          return BackdropFilter(
                            filter: ui.ImageFilter.shader(_lensShader!),
                            child: const SizedBox.expand(),
                          );
                        },
                      ),
                    ),
                  // ── the glass over it ──
                  if (_glassShader != null)
                    Positioned.fill(
                      child: CustomPaint(
                        painter: _GlassPainter(engine, _glassShader!, _frame),
                      ),
                    ),
                  // ── the + glyph surfaces over the last stretch of the shrink ──
                  ValueListenableBuilder<int>(
                    valueListenable: _frame,
                    builder: (context, _, _) => Positioned(
                      left: engine!.cx - 30 + engine.cxOff,
                      top: engine.cy - 30,
                      width: 60,
                      height: 60,
                      child: Opacity(
                        opacity: _interp(
                          engine.radius,
                          engine.r1 * 1.2,
                          engine.r1 * 1.7,
                          1,
                          0,
                        ),
                        child: Center(
                          child: Transform.translate(
                            offset: const Offset(0, -3),
                            child: Text(
                              '+',
                              style: TextStyle(
                                color: theme.colors.plus,
                                fontSize: 38,
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  ..._copy(engine),
                  _pill(engine),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _background(_GlassEngine engine) =>
      CustomPaint(painter: _LayersPainter(engine, _base, _glow, _frame));

  /// The gate copy (wordmark, hint) and the open-state copy (headline, struck line, rotating third line).
  List<Widget> _copy(_GlassEngine engine) {
    final h = engine.height, u = engine.u, sx = engine.ut;
    final colors = theme.colors, copy = theme.copy;
    final body = TextStyle(
      color: colors.ink,
      fontSize: 32 * sx,
      height: 38 / 32,
      letterSpacing: -0.7 * sx,
      fontWeight: FontWeight.w500,
    );
    final fs = 32 * sx;
    // Blink: where each block goes. Portrait keeps the original's places; a wide window centres the gate copy and
    // puts the open copy, then the action, in the right-hand column.
    final w = engine.width;
    // the gate is centred in every window (the sphere only moves aside once open)
    final gateW = w;
    final wordSize = engine.wide ? math.min(0.4 * h, 0.32 * w) : 230 * u;
    final wordTop = engine.wide
        ? math.max(0.0, (engine.cy0 - engine.r0 - wordSize) / 2)
        : h * 0.4368 - 115 * u;
    final hintTop = engine.wide ? h * 0.86 : h * 0.8853;
    final openL = engine.wide ? w * 0.55 : 0.0;
    final openR = engine.wide ? 24.0 : 0.0;
    final openTop = engine.openTop;
    // a wide window brings the open copy in from the right as the sphere moves left
    double slideIn(double v) => engine.wide ? (1 - v) * 56 * sx : 0;
    return [
      // gate copy: fade + defocus, driven by where the drag is
      Positioned(
        left: 0,
        width: gateW,
        top: wordTop,
        height: wordSize,
        child: ValueListenableBuilder<int>(
          valueListenable: _frame,
          builder: (context, _, child) => _Soft(
            fade: _interp(engine.p, 0.08, 0.62, 1, 0),
            soften: _interp(engine.p, 0.05, 0.60, 0, 13),
            child: child!,
          ),
          child: Center(child: theme.wordmark(wordSize)),
        ),
      ),
      // Blink: three chevrons climb over and over above the hint, toward where to swipe; they go with the hint
      Positioned(
        left: 0,
        width: gateW,
        top: hintTop - 40 * sx,
        height: 36 * sx,
        child: ValueListenableBuilder<int>(
          valueListenable: _frame,
          builder: (context, _, child) => _Soft(
            fade: _interp(engine.p, 0.04, 0.22, 1, 0),
            soften: 0,
            child: child!,
          ),
          child: ExcludeSemantics(
            child: _SwipeCue(color: colors.hint, size: 20 * sx),
          ),
        ),
      ),
      // the hint goes soft and out within the first push, and is carried a little with the liquid
      Positioned(
        left: 0,
        width: gateW,
        top: hintTop,
        height: 22 * sx,
        child: ValueListenableBuilder<int>(
          valueListenable: _frame,
          builder: (context, _, child) => Transform.translate(
            offset: Offset(
              engine.sloshX * engine.radius * 0.04,
              engine.sloshY * engine.radius * 0.04,
            ),
            child: _Soft(
              fade: _interp(engine.p, 0.06, 0.30, 1, 0),
              soften: _interp(engine.p, 0.04, 0.28, 0, 12),
              child: child!,
            ),
          ),
          child: Text(
            copy.hint,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: colors.hint,
              fontSize: 15 * sx,
              height: 20 / 15,
              fontWeight: FontWeight.w500,
              letterSpacing: -0.1,
            ),
          ),
        ),
      ),
      // open-state copy; the third line sits right under its two lines (in the reference 0.7032 h = 0.6163 h + 76),
      // so a short window, where the text keeps its minimum size, never runs one into the other
      Positioned(
        left: openL,
        right: openR,
        top: openTop,
        child: AnimatedBuilder(
          animation: _shown,
          builder: (context, child) => Transform.translate(
            offset: Offset(slideIn(_shown.value), 0),
            child: _Soft(
              fade: _shown.value,
              soften: (1 - _shown.value) * 14,
              child: child!,
            ),
          ),
          child: Column(
            children: [
              Text(copy.headline, style: body, textAlign: TextAlign.center),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Stack(
                    children: [
                      Text(copy.struck, style: body),
                      Positioned(
                        left: 0,
                        right: 0,
                        top:
                            38 * sx * 0.5 + fs * 0.36 - fs * 0.234 - fs * 0.052,
                        height: fs * 0.104,
                        child: ColoredBox(color: colors.ink),
                      ),
                    ],
                  ),
                  Text(' ${copy.kept}', style: body),
                ],
              ),
            ],
          ),
        ),
      ),
      Positioned(
        left: openL,
        right: openR,
        top: openTop + 76 * sx,
        height: 38 * sx,
        child: AnimatedBuilder(
          animation: Listenable.merge([_shown, _thirdFade, _thirdSoft, _wipe]),
          builder: (context, _) => Transform.translate(
            offset: Offset(slideIn(_shown.value), 0),
            child: _WipeLine(
              text: copy.phrases[_phrase],
              style: body,
              fade: _thirdFade.value,
              soften: _thirdSoft.value,
              wipe: _wipe.value,
            ),
          ),
        ),
      ),
    ];
  }

  /// The call to action: inert until it has appeared.
  Widget _pill(_GlassEngine engine) {
    final s = engine.ut;
    final w = engine.width;
    final colL = engine.wide ? w * 0.55 : 0.0;
    final colW = engine.wide ? w - colL - 24 : w;
    final pw = math.min(302 * s, colW - 16);
    return Positioned(
      left: colL + (colW - pw) / 2,
      top: engine.wide
          ? engine.openTop + 76 * engine.ut + 38 * engine.ut + 28
          : engine.height * 0.8848,
      width: pw,
      height: 58.7 * s,
      child: AnimatedBuilder(
        animation: _shown,
        builder: (context, child) {
          final v = _shown.value;
          return IgnorePointer(
            ignoring: v <= 0.9,
            child: Opacity(
              opacity: v.clamp(0.0, 1.0),
              child: Transform.translate(
                // from the right with the words in a wide window, else up from below
                offset: engine.wide
                    ? Offset((1 - v) * 56 * s, 0)
                    : Offset(0, (1 - v) * 10 * s),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: _interpColor(
                      v,
                      theme.colors.pillFrom,
                      theme.colors.pillTo,
                    ),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: child,
                ),
              ),
            ),
          );
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _press,
          child: Center(
            child: Text(
              theme.copy.cta,
              style: TextStyle(
                color: theme.colors.pillText,
                fontSize: 17,
                fontWeight: FontWeight.w600,
                letterSpacing: -0.2,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// copy.tsx Soft: a block that fades and goes out of focus without moving.
class _Soft extends StatelessWidget {
  const _Soft({required this.fade, required this.soften, required this.child});

  final double fade, soften;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final sigma = soften * _sigmaPerIntensity;
    final blurred = sigma > 0.05
        ? ImageFiltered(
            imageFilter: ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
            child: child,
          )
        : child;
    return Opacity(opacity: fade.clamp(0.0, 1.0), child: blurred);
  }
}

const _ramp =
    0.34; // width of the out-of-focus front, as a fraction of the line
const _soft =
    26.0; // how far out of focus a word is before the front reaches it

/// copy.tsx WipeLine: a reveal front sweeps left to right; ahead of it the words are laid out but out of focus,
/// behind it they are sharp. Each word's place is the midpoint of its character span.
class _WipeLine extends StatelessWidget {
  const _WipeLine({
    required this.text,
    required this.style,
    required this.fade,
    required this.soften,
    required this.wipe,
  });

  final String text;
  final TextStyle style;
  final double fade, soften, wipe;

  @override
  Widget build(BuildContext context) {
    final words = text.split(' ');
    var start = 0;
    final front = -_ramp + wipe * (1 + _ramp * 2);
    final children = <Widget>[];
    for (var i = 0; i < words.length; i++) {
      final w = words[i];
      final at = (start + w.length * 0.5) / text.length;
      start += w.length + 1;
      final t = ((front - at) / _ramp + 0.5).clamp(0.0, 1.0);
      final sigma = ((1 - t) * _soft + soften) * _sigmaPerIntensity;
      final word = Text(i > 0 ? ' $w' : w, style: style);
      children.add(
        Opacity(
          opacity: t,
          child: sigma > 0.05
              ? ImageFiltered(
                  imageFilter: ui.ImageFilter.blur(
                    sigmaX: sigma,
                    sigmaY: sigma,
                  ),
                  child: word,
                )
              : word,
        ),
      );
    }
    return Opacity(
      opacity: fade.clamp(0.0, 1.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: children,
      ),
    );
  }
}

class _OrbPainter extends CustomPainter {
  _OrbPainter(this.engine, this.images, Listenable frame)
    : super(repaint: frame);

  final _GlassEngine engine;
  final List<ui.Image?> images;

  @override
  void paint(Canvas canvas, Size size) {
    // the plume moves with the sphere in a wide window
    canvas
      ..save()
      ..translate(engine.plumeDx, 0);
    engine.orbs.paint(canvas, images, engine.pu);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_OrbPainter old) =>
      old.engine != engine || old.images != images;
}

class _GlassPainter extends CustomPainter {
  _GlassPainter(this.engine, this.shader, Listenable frame)
    : super(repaint: frame);

  final _GlassEngine engine;
  final ui.FragmentShader shader;

  @override
  void paint(Canvas canvas, Size size) {
    engine.glass(shader);
    final r = engine.radius * 1.36;
    canvas.drawRect(
      Rect.fromLTWH(engine.sphereX - r, engine.cy - r, r * 2, r * 2),
      Paint()..shader = shader,
    );
  }

  @override
  bool shouldRepaint(_GlassPainter old) =>
      old.engine != engine || old.shader != shader;
}

/// Astro's still in two layers: the stars, and the horizon glow added as light, which dissipates as the sphere rises
/// and flares as the stickers fall into the drain.
class _LayersPainter extends CustomPainter {
  _LayersPainter(this.engine, this.base, this.glow, Listenable frame)
    : super(repaint: frame);

  final _GlassEngine engine;
  final ui.Image? base, glow;

  void _cover(
    Canvas canvas,
    Size size,
    ui.Image image,
    double alpha,
    BlendMode blend,
  ) {
    if (alpha <= 0) return;
    final scale = math.max(
      size.width / image.width,
      size.height / image.height,
    );
    final sw = size.width / scale, sh = size.height / scale;
    final src = Rect.fromLTWH(
      (image.width - sw) / 2,
      (image.height - sh) / 2,
      sw,
      sh,
    );
    canvas.drawImageRect(
      image,
      src,
      Offset.zero & size,
      Paint()
        ..blendMode = blend
        ..filterQuality = FilterQuality.medium
        ..color = Color.fromRGBO(255, 255, 255, alpha.clamp(0.0, 1.0)),
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final b = base, g = glow;
    if (b != null) _cover(canvas, size, b, 1, BlendMode.srcOver);
    if (g != null) {
      _cover(
        canvas,
        size,
        g,
        _interp(engine.p, 0.04, 0.70, 1, 0),
        BlendMode.plus,
      );
      _cover(
        canvas,
        size,
        g,
        math.min(0.85, engine.feed * 0.85),
        BlendMode.plus,
      );
    }
  }

  @override
  bool shouldRepaint(_LayersPainter old) =>
      old.engine != engine || old.base != base || old.glow != glow;
}

/// Blink: the swipe cue over the gate's hint, three chevrons that climb and fade over and over (1.8 s, staggered by
/// 0.3 s). Still under Reduce Motion.
class _SwipeCue extends StatefulWidget {
  const _SwipeCue({required this.color, required this.size});

  final Color color;
  final double size;

  @override
  State<_SwipeCue> createState() => _SwipeCueState();
}

class _SwipeCueState extends State<_SwipeCue>
    with SingleTickerProviderStateMixin {
  late final _loop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (still) {
      _loop.stop();
    } else if (!_loop.isAnimating) {
      _loop.repeat();
    }
  }

  @override
  void dispose() {
    _loop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final s = widget.size;
    Widget chevron(double t, double opacity) => Positioned(
      left: 0,
      right: 0,
      top: s * 0.8 * (1 - t),
      child: Opacity(
        opacity: opacity.clamp(0.0, 1.0),
        child: Center(
          child: CustomPaint(
            size: Size(s, s * 0.6),
            painter: _Chevron(widget.color),
          ),
        ),
      ),
    );
    if (still) return Stack(children: [chevron(0.6, 1)]);
    return AnimatedBuilder(
      animation: _loop,
      builder: (context, _) => Stack(
        children: [
          for (var i = 0; i < 3; i++)
            () {
              final t = (_loop.value - i * 0.3 / 1.8) % 1.0;
              final eased = const Cubic(0.23, 1, 0.32, 1).transform(t);
              final fade = t < 0.25 ? t / 0.25 : 1 - (t - 0.25) / 0.75;
              return chevron(eased, fade * 0.9);
            }(),
        ],
      ),
    );
  }
}

class _Chevron extends CustomPainter {
  const _Chevron(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.15, h * 0.85)
        ..lineTo(w * 0.5, h * 0.2)
        ..lineTo(w * 0.85, h * 0.85),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.11
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_Chevron old) => old.color != color;
}
