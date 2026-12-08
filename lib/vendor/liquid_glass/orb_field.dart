import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import 'cookbook.dart';

/// orb-field.tsx: what comes out of the sphere. The cookbook's stickers surface through the button's own glass,
/// tumble, and settle into a plume that keeps breathing above it; the finger pushes them around. When the sphere is
/// sent back down they leave one of two ways ([ReturnMode]). Units are reference points and seconds.

/// Big hero stickers read as the subject; the small ones are confetti around them. Deliberately uneven.
const stickerSizes = <double>[
  104,
  82,
  76,
  93,
  87,
  68,
  46,
  58,
  52,
  55,
  98,
  49,
  43,
  54,
  36,
  91,
  47,
  41,
  35,
  62,
  85,
  32,
  50,
  30,
  39,
  27,
  44,
  24,
  71,
  40,
  33,
  64,
  29,
  57,
  45,
  26,
  79,
  31,
  22,
  37,
];
final _n = stickerSizes.length;

// per-particle slots: x, y, vx, vy, scale, alive, phase, homeX, homeY, rot, vrot,
// heading, stretch, r0, th0, delay, dur, wind, leaving
const _k = 19;

/// the first sticker surfaces this long after the button has settled (ms)
const _emitDelay = 350.0;

// the stardust shed on the way in (vortex only): a ring buffer of motes x, y, vx, vy, life (s), life0
const _m = 260;
const _km = 6;
const _sinkR = 20.0; // the event horizon: inside this, a sticker is gone

final _random = math.Random();
double _rnd() => _random.nextDouble();
double _pow(double a, double b) => math.pow(a, b).toDouble();
double _hypot(double x, double y) => math.sqrt(x * x + y * y);

/// Sticker emission modes (the original's shared `mode`).
abstract final class Mode {
  static const idle = 0;
  static const emit = 1;
  static const leave = 2;
}

class OrbField {
  OrbField(
    this.width,
    this.height,
    ReturnMode returnMode,
    this.originX, {
    this.reach = 1,
  }) : _vortex = returnMode == ReturnMode.vortex,
       _sinkX = originX,
       _sinkY = height {
    for (var i = 0; i < _n; i++) {
      _s[i * _k + 6] = _rnd() * math.pi * 2;
      _s[i * _k + 9] = (_rnd() * 2 - 1) * 0.5;
    }
    _seedHomes();
  }

  final double width;
  final double height;
  final double originX;
  final bool _vortex;
  final _s = Float64List(_n * _k);
  final _d = Float64List(_m * _km);
  int _dustHead = 0;
  double _emitT = -1;
  double _leaveT = 0;
  int _leaving = 0;
  int _lastMode = 0;
  double _clock = 0;

  /// Blink: how far up the plume reaches, 1 = the original's; less in a short window.
  final double reach;

  // the drain: the centre of the gate dome, on the bottom edge of the page
  final double _sinkX;
  final double _sinkY;

  /// Where each sticker wants to sit: a plume rising off the button, narrow at the base and opening out as it climbs,
  /// with a few strays thrown wide.
  void _seedHomes() {
    final s = _s;
    for (var i = 0; i < _n; i++) {
      final b = i * _k;
      final big = stickerSizes[i] / 104;
      final t = _rnd();
      final spread = 34 + t * 178;
      final stray = i % 7 == 3;
      s[b + 7] = (_rnd() * 2 - 1) * spread * (stray ? 1.8 : 1 - 0.3 * big);
      s[b + 8] = (-40 - t * 545 - (stray ? 90 : 0)) * reach;
      // a few of the small ones hang about the button itself, so there is always something drifting through the
      // glass for it to bend
      if (i % 6 == 4 && stickerSizes[i] < 82) {
        s[b + 7] = (_rnd() * 2 - 1) * 40;
        s[b + 8] = -14 + (_rnd() * 2 - 1) * 30;
      }
    }
  }

  void _mote(double x, double y, double vx, double vy, double life) {
    final c = _dustHead * _km;
    _dustHead = (_dustHead + 1) % _m;
    _d[c] = x;
    _d[c + 1] = y;
    _d[c + 2] = vx;
    _d[c + 3] = vy;
    _d[c + 4] = life;
    _d[c + 5] = life;
  }

  /// One frame; [frameDt] is the time since the last frame in seconds. Returns how much matter fell into the drain
  /// this frame (the screen feeds it into the glow flare).
  double step(
    double frameDt,
    int m,
    double oy,
    bool touchOn,
    double touchX,
    double touchY,
    double windX,
    double windY,
  ) {
    final s = _s;
    final d = _d;
    final dt = math.min(0.05, frameDt);
    _clock += dt;
    final ox = originX;

    if (m != _lastMode) {
      if (m == Mode.emit) {
        _emitT = 0;
        // leaving pushed every sticker off the page; a fresh plume needs fresh homes or the second run hides above
        // the top edge
        _seedHomes();
        for (var i = 0; i < _n; i++) {
          final b = i * _k;
          // one still on its way out finishes first; it is born again through the button once it has gone
          if (s[b + 5] > 0 && s[b + 18] > 0) continue;
          s[b] = ox;
          s[b + 1] = oy;
          s[b + 2] = 0;
          s[b + 3] = 0;
          s[b + 4] = 0;
          s[b + 5] = 0;
          s[b + 11] = 0;
          s[b + 12] = 0;
          s[b + 18] = 0;
        }
      } else if (m == Mode.leave) {
        _leaveT = 0;
        for (var i = 0; i < _n; i++) {
          final b = i * _k;
          if (s[b + 5] <= 0) continue;
          // only the vortex must finish its exit after the sphere reaches home; Sky returns to its floating forces
          // and fades when the mode becomes idle
          s[b + 18] = _vortex ? 1 : 0;
          if (!_vortex) {
            // let go: a shove apart and a first tumble, then gravity does the rest
            s[b + 2] += (_rnd() - 0.5) * 90;
            s[b + 3] += 40 + _rnd() * 160;
            s[b + 10] += (_rnd() - 0.5) * 3.0;
            continue;
          }
          // every sticker gets its own way down: where it starts, when it is taken (nearest the drain first), how
          // long it takes, how tightly it winds. All are gone within the second.
          final dx = s[b] - _sinkX;
          final dy = s[b + 1] - _sinkY;
          final r0 = math.max(1.0, _hypot(dx, dy));
          final far = math.min(1.0, r0 / 900);
          s[b + 13] = r0;
          s[b + 14] = math.atan2(dy, dx);
          s[b + 15] = 0.02 + 0.12 * far + _rnd() * 0.05;
          s[b + 16] = 0.30 + 0.28 * far + _rnd() * 0.08;
          // one arm: everything winds the same way, so the plume pours into the drain as a single stream
          s[b + 17] = 0.42 + _rnd() * 0.30;
          s[b + 10] = 0.6 + _rnd() * 1.2;
        }
      }
      _lastMode = m;
    }

    if (_emitT >= 0) _emitT += dt * 1000;
    if (m == Mode.leave || _leaving > 0) _leaveT += dt;
    final t = _clock;
    // the drain's grip on the dust builds over the first beat
    final ramp = math.min(1.0, _leaveT / 0.30);
    final pull = 0.25 + 0.75 * ramp * ramp;
    var swallowed = 0.0;
    var stillLeaving = 0;

    for (var i = 0; i < _n; i++) {
      final b = i * _k;
      final r = stickerSizes[i] * 0.5;

      if (m == Mode.emit &&
          _emitT >= 0 &&
          s[b + 5] == 0 &&
          _emitT > _emitDelay + i * 30) {
        // most rise up through the button's own glass, already big enough to see, so the lens magnifies and splits
        // them on the way out; the rest surface as specks just above it and grow as they climb
        final ang = -math.pi / 2 + (_rnd() - 0.5) * 1.2;
        final sp = 90 + _rnd() * 200;
        if (i % 5 != 2) {
          final a2 = _rnd() * math.pi * 2;
          final rr = math.sqrt(_rnd()) * 26;
          s[b] = ox + math.cos(a2) * rr;
          s[b + 1] = oy + 8 + math.sin(a2) * rr * 0.6;
          s[b + 4] = 0.34;
        } else {
          s[b] = ox + (_rnd() - 0.5) * 120;
          s[b + 1] = oy - 50 - _rnd() * 70;
          s[b + 4] = 0.16;
        }
        s[b + 2] = math.cos(ang) * sp;
        s[b + 3] = math.sin(ang) * sp;
        s[b + 5] = 1;
        s[b + 10] = (_rnd() - 0.5) * 3.2;
        s[b + 11] = 0;
        s[b + 12] = 0;
        s[b + 18] = 0;
      }
      if (s[b + 5] <= 0) continue;

      var vx = s[b + 2];
      var vy = s[b + 3];
      final out = m == Mode.leave || (_vortex && s[b + 18] > 0);

      if (out && _vortex) {
        stillLeaving += 1;
        // the fall in: a log spiral into the drain; the radius closes on an ease-in, so the first beat is a lean and
        // the last is a jet, and the winding only whips round near the core
        final tau = _leaveT - s[b + 15];
        final r0 = s[b + 13];
        if (tau > 0) {
          final u = math.min(1.0, tau / s[b + 16]);
          final e = u * u;
          final rad = r0 * (1 - e);
          final th = s[b + 14] + s[b + 17] * math.log(r0 / math.max(rad, 6));
          final nx = _sinkX + math.cos(th) * rad;
          final ny = _sinkY + math.sin(th) * rad;
          vx = (nx - s[b]) / dt;
          vy = (ny - s[b + 1]) / dt;
          s[b] = nx;
          s[b + 1] = ny;
          // it shrinks into the drain and spins up as it goes
          s[b + 4] = 0.12 + 0.88 * _pow(math.min(1.0, rad / 260), 0.8);
          s[b + 10] += (s[b + 10] == 0 ? 1 : s[b + 10].sign) * 26 * e * dt;
          if (u >= 1 || rad < _sinkR) {
            s[b + 5] = 0;
            s[b + 18] = 0;
            swallowed += 0.6 + 0.4 * (stickerSizes[i] / 104);
            // a splash of dust where it went in
            for (var k = 0; k < 5; k++) {
              final a2 = _rnd() * math.pi * 2;
              final spd = 120 + _rnd() * 260;
              _mote(
                _sinkX,
                _sinkY - 6,
                math.cos(a2) * spd,
                math.sin(a2) * spd - 120,
                0.30 + _rnd() * 0.25,
              );
            }
            continue;
          }
        } else {
          // not taken yet: it hangs where it is, with the lightest drift
          vx *= _pow(0.05, dt);
          vy *= _pow(0.05, dt);
          s[b] += vx * dt;
          s[b + 1] += vy * dt;
        }
        s[b + 2] = vx;
        s[b + 3] = vy;
        s[b + 9] += s[b + 10] * dt;
        final sp = _hypot(vx, vy);

        // motion smear: rotate into the heading and stretch along it
        if (sp > 40) s[b + 11] = math.atan2(vy, vx);
        final st = math.min(0.9, math.max(0.0, (sp - 450) / 2400));
        s[b + 12] += (st - s[b + 12]) * math.min(1.0, dt * 16);

        // stardust shed along the way, more the faster it goes
        if (sp > 200) {
          final n = sp > 1400
              ? 4
              : sp > 600
              ? 3
              : 2;
          final ux = vx / math.max(1.0, sp);
          final uy = vy / math.max(1.0, sp);
          for (var k = 0; k < n; k++) {
            final off = (_rnd() - 0.5) * stickerSizes[i] * 0.45;
            final back = _rnd() * stickerSizes[i] * 0.3;
            _mote(
              s[b] - ux * back - uy * off,
              s[b + 1] - uy * back + ux * off,
              vx * (0.25 + 0.30 * _rnd()) + (_rnd() - 0.5) * 80,
              vy * (0.25 + 0.30 * _rnd()) + (_rnd() - 0.5) * 80,
              0.45 + _rnd() * 0.40,
            );
          }
        }
        continue;
      }

      if (s[b + 4] < 1) s[b + 4] = math.min(1.0, s[b + 4] + dt * 3.6);
      s[b + 12] *= _pow(0.02, dt);

      if (out) {
        stillLeaving += 1;
        // falling: gravity and a little sway, nothing holds them any more
        vy += 1500 * dt;
        vx += math.sin(t * 1.3 + s[b + 6]) * 30 * dt;
      } else {
        vy -= 16 * dt; // buoyancy
        vx += math.sin(t * 0.85 + s[b + 6]) * 11 * dt; // wander
        vy += math.cos(t * 0.65 + s[b + 6] * 1.3) * 7 * dt;
        final hx = ox + s[b + 7];
        final hy = oy + s[b + 8];
        vx += (hx - s[b]) * 2.0 * dt;
        vy += (hy - s[b + 1]) * 2.0 * dt;
      }

      if (touchOn) {
        final dx = s[b] - touchX;
        final dy = s[b + 1] - touchY;
        final dd = _hypot(dx, dy);
        const reach = 170.0;
        if (dd < reach && dd > 0.5) {
          final f = (1 - dd / reach) * 2600 * dt;
          vx += (dx / dd) * f;
          vy += (dy / dd) * f;
          s[b + 10] += (dx / dd) * 0.9 * dt * 12;
        }
        vx += windX * 0.09;
        vy += windY * 0.09;
      }

      for (var j = 0; j < _n; j++) {
        if (j == i) continue;
        final c = j * _k;
        if (s[c + 5] <= 0) continue;
        final dx = s[b] - s[c];
        final dy = s[b + 1] - s[c + 1];
        final dd = _hypot(dx, dy);
        final minD = (r + stickerSizes[j] * 0.5) * 0.86;
        if (dd < minD && dd > 0.1) {
          final f = (minD - dd) * 13 * dt;
          vx += (dx / dd) * f;
          vy += (dy / dd) * f;
        }
      }

      final pad = -r * 0.5;
      if (s[b] < pad) vx += (pad - s[b]) * 6 * dt;
      if (s[b] > width - pad) vx -= (s[b] - (width - pad)) * 6 * dt;
      if (!out) {
        if (s[b + 1] < -r * 1.3) vy += (-r * 1.3 - s[b + 1]) * 8 * dt;
        final floor = (i % 6 == 4 && stickerSizes[i] < 82)
            ? oy + r
            : oy - r * 0.8;
        if (s[b + 1] > floor) vy -= (s[b + 1] - floor) * 10 * dt;
      }

      final drag = _pow(out ? 0.55 : 0.07, dt);
      vx *= drag;
      vy *= drag;
      s[b + 2] = vx;
      s[b + 3] = vy;
      s[b] += vx * dt;
      s[b + 1] += vy * dt;

      // tumble: spin bleeds off, then settles into a slow rock
      s[b + 10] *= _pow(out ? 0.6 : 0.25, dt);
      s[b + 9] += s[b + 10] * dt + math.sin(t * 0.7 + s[b + 6]) * 0.09 * dt;

      if (out && s[b + 1] > height + r * 1.5) {
        s[b + 5] = 0;
        s[b + 18] = 0;
      }
      if (m == Mode.idle && !out) {
        s[b + 5] = math.max(0.0, s[b + 5] - dt * 0.65);
      }
    }

    // the dust: every mote feels the same drain, so the trails bend into the spiral too
    if (_vortex) {
      for (var q = 0; q < _m; q++) {
        final c = q * _km;
        if (d[c + 4] <= 0) continue;
        d[c + 4] -= dt;
        final dx = _sinkX - d[c];
        final dy = _sinkY - d[c + 1];
        final dist = math.max(1.0, _hypot(dx, dy));
        final g =
            (700 + 7e5 / math.max(dist, 60)) * (m == Mode.leave ? pull : 0.3);
        final nx = dx / dist;
        final ny = dy / dist;
        d[c + 2] += (nx * g - ny * g * 0.30) * dt;
        d[c + 3] += (ny * g + nx * g * 0.30) * dt;
        final dr = _pow(0.25, dt);
        d[c + 2] *= dr;
        d[c + 3] *= dr;
        d[c] += d[c + 2] * dt;
        d[c + 1] += d[c + 3] * dt;
        if (dist < _sinkR * 0.6) d[c + 4] = 0;
      }
    }

    _leaving = stillLeaving;
    return swallowed;
  }

  final _bright = <Offset>[];
  final _dim = <Offset>[];
  final _imagePaint = Paint()..filterQuality = FilterQuality.medium;

  /// The dust in two depths (young motes bright, old ones fading behind), then the stickers; [scale] maps reference
  /// points to the canvas.
  void paint(Canvas canvas, List<ui.Image?> images, double scale) {
    final s = _s;
    final d = _d;
    if (_vortex) {
      _bright.clear();
      _dim.clear();
      for (var q = 0; q < _m; q++) {
        final c = q * _km;
        if (d[c + 4] <= 0) continue;
        (d[c + 4] > d[c + 5] * 0.55 ? _bright : _dim).add(
          Offset(d[c] * scale, d[c + 1] * scale),
        );
      }
      canvas.drawPoints(
        ui.PointMode.points,
        _dim,
        Paint()
          ..color = const Color(0x6196C8FF)
          ..strokeWidth = 1.6 * scale
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawPoints(
        ui.PointMode.points,
        _bright,
        Paint()
          ..color = const Color(0xEBE1F2FF)
          ..strokeWidth = 2.4 * scale
          ..strokeCap = StrokeCap.round,
      );
    }
    for (var i = 0; i < _n; i++) {
      final b = i * _k;
      final alpha = s[b + 5];
      final img = images[i];
      if (alpha <= 0 || img == null) continue;
      final size = stickerSizes[i] * scale;
      final st = s[b + 12];
      final h = s[b + 11];
      // the smear: lean into the heading, stretch along it and thin across it, then the sticker's own spin
      canvas
        ..save()
        ..translate(s[b] * scale, s[b + 1] * scale)
        ..rotate(h)
        ..scale(1 + st * 0.9, 1 - st * 0.42)
        ..rotate(-h)
        ..scale(math.max(0.001, s[b + 4]))
        ..rotate(s[b + 9]);
      _imagePaint.color = Color.fromRGBO(255, 255, 255, alpha.clamp(0.0, 1.0));
      // fit contain: the art is square
      canvas.drawImageRect(
        img,
        Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
        Rect.fromLTWH(-size / 2, -size / 2, size, size),
        _imagePaint,
      );
      canvas.restore();
    }
  }
}
