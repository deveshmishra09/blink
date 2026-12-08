import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../application/engine_commands.dart';
import '../../domain/break_state.dart';
import '../../domain/formatting.dart';
import '../../domain/settings.dart';
import '../theme.dart';
import '../widgets/mascot.dart';

/// easeOutQuad-like curve BreakTimer uses for the card (Study Table 6.5).
const Cubic breakCurve = Cubic(0.25, 0.46, 0.45, 0.94);

/// Backdrop colour: each channel of the primary colour times 0.3.
Color backdropColor(Color c) =>
    Color.from(alpha: 1, red: c.r * 0.3, green: c.g * 0.3, blue: c.b * 0.3);

/// The break card, with the backdrop when full screen (FR-OVL-4 to 7).
class BreakCardOverlay extends StatelessWidget {
  const BreakCardOverlay({
    required this.session,
    required this.settings,
    required this.fullScreen,
    required this.now,
    required this.closing,
    required this.onPressed,
    super.key,
  });

  final BreakSession session;
  final Settings settings;
  final bool fullScreen;
  final DateTime now;
  final bool closing;
  final ValueChanged<OverlayButton> onPressed;

  @override
  Widget build(BuildContext context) {
    final background = parseHex(settings.backgroundColor)!;
    if (!fullScreen) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(12),
          // The native window is sized for the card; should it be shorter
          // (a large font, a short landscape screen), the card shrinks to
          // fit rather than overflow.
          child: LayoutBuilder(
            builder: (context, c) => FittedBox(
              fit: BoxFit.scaleDown,
              child: SizedBox(
                width: c.maxWidth.clamp(0.0, 500.0),
                child: _AnimatedCard(
                  closing: closing,
                  child: BreakCard(
                    session: session,
                    settings: settings,
                    now: now,
                    closing: closing,
                    onPressed: onPressed,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }
    return Stack(
      fit: StackFit.expand,
      children: [
        // The break page in the break colour (v2-final). The backdrop
        // opacity setting lets a little of the app show through, never so
        // much that the text stops being readable. It fades after the
        // content on close (300 ms delay).
        TweenAnimationBuilder<double>(
          tween: Tween(
            begin: 0,
            end: closing ? 0 : breakPageAlpha(settings.backdropOpacity),
          ),
          duration: const Duration(milliseconds: 500),
          curve: closing ? const Interval(0.6, 1) : Curves.linear,
          builder: (context, opacity, _) =>
              ColoredBox(color: background.withValues(alpha: opacity)),
        ),
        _AnimatedCard(
          closing: closing,
          child: BreakScreen(
            session: session,
            settings: settings,
            now: now,
            closing: closing,
            onPressed: onPressed,
          ),
        ),
      ],
    );
  }
}

/// Page opacity of the full-screen break for a backdrop opacity setting:
/// the setting's 20 to 100 percent maps to 85 to 100 percent.
double breakPageAlpha(double backdropOpacity) =>
    .85 + .15 * ((backdropOpacity - .2) / .8).clamp(0.0, 1.0);

/// Progress of the break at [now]: (fraction done, milliseconds left).
(double, int) breakProgress(BreakSession session, DateTime now) {
  final end = session.endTime!;
  final start = session.phaseStartedAt;
  final at = session.pausedAt ?? now;
  final totalMs = end.difference(start).inMilliseconds;
  final leftMs = end.difference(at).inMilliseconds.clamp(0, totalMs);
  return (totalMs == 0 ? 1.0 : 1 - leftMs / totalMs, leftMs);
}

/// How long the mascot blinks in the ring before the breathing disc takes
/// over (one pass of its loop).
const Duration mascotIntro = Duration(milliseconds: 7600);

/// The full-screen break (v5): cue, title, a 60-tick ring that drains
/// clockwise around a breathing disc with the time, the message, and
/// slide to end. As the break starts the mascot blinks once in the ring
/// above the time left. In landscape the ring fills the height on the
/// left; beside it one centred block: cue, title, message, progress with
/// the end time, then the slider.
class BreakScreen extends StatelessWidget {
  const BreakScreen({
    required this.session,
    required this.settings,
    required this.now,
    required this.closing,
    required this.onPressed,
    super.key,
  });

  final BreakSession session;
  final Settings settings;
  final DateTime now;
  final bool closing;
  final ValueChanged<OverlayButton> onPressed;

  @override
  Widget build(BuildContext context) {
    final background = parseHex(settings.backgroundColor)!;
    final foreground = parseHex(settings.textColor)!;
    final highlight = Color(settings.highlightColor.argb);
    final onHighlight = Color(settings.highlightColor.onArgb);
    final (fraction, leftMs) = breakProgress(session, now);
    final still = MediaQuery.disableAnimationsOf(context);
    final elapsed = now.difference(session.phaseStartedAt);
    final intro =
        settings.breakMascot && !still && elapsed < mascotIntro && !closing;
    // 4 s in, 4 s out, from the start of the break.
    final cycle = (elapsed.inMilliseconds % 8000) / 8000;
    final inhale = cycle < .5;
    final eased = Curves.easeInOut.transform(
      inhale ? cycle * 2 : 2 - cycle * 2,
    );
    final scale = still ? 1.0 : .82 + .18 * eased;
    final size = MediaQuery.sizeOf(context);
    final landscape = size.width > size.height && size.height < 520;
    // Under 360 tall the words need every line: the "Breathe in / out" cue
    // goes (the disc still pulses with the breath).
    final cramped = landscape && size.height < 360;
    final kicker = Text(
      intro
          ? 'Close your eyes'
          : still
          ? 'Breathe'
          : (inhale ? 'Breathe in' : 'Breathe out'),
      textAlign: landscape ? TextAlign.start : TextAlign.center,
      style: TextStyle(fontSize: 13, color: foreground.withValues(alpha: .6)),
    );
    // Portrait caps the title at three lines so the ring keeps its room
    // (a screen reader still reads it whole); landscape scrolls it with
    // the message.
    final title = Text(
      settings.breakTitle,
      maxLines: landscape ? null : 3,
      overflow: landscape ? null : TextOverflow.ellipsis,
      textAlign: landscape ? TextAlign.start : TextAlign.center,
      style: TextStyle(
        // A short landscape screen gets a smaller title so the message
        // still shows beside the ring.
        fontSize: landscape ? (size.height < 400 ? 26 : 34) : 28,
        height: 1.1,
        fontWeight: FontWeight.w300,
        letterSpacing: -1,
        color: foreground,
      ),
    );
    final message = Text(
      settings.breakMessage,
      textAlign: landscape ? TextAlign.start : TextAlign.center,
      style: TextStyle(
        fontSize: 14.5,
        height: 1.55,
        color: foreground.withValues(alpha: .72),
      ),
    );
    final time = Text(
      remaining(leftMs),
      style: TextStyle(
        fontSize: 46,
        fontWeight: FontWeight.w300,
        letterSpacing: -2,
        color: intro ? foreground : onHighlight,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
    // The ring at its size; inside it the mascot over the time, or the
    // breathing disc with the time.
    Widget ring(double size) => Semantics(
      label: 'Time remaining',
      liveRegion: true,
      // Announced as minutes so TalkBack speaks once a minute.
      value: '${(leftMs / 60000).ceil()} minutes',
      excludeSemantics: true,
      child: SizedBox.square(
        dimension: size,
        child: CustomPaint(
          painter: _RingPainter(
            left: 1 - fraction,
            lit: highlight,
            tick: foreground.withValues(alpha: .16),
          ),
          child: Center(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 400),
              child: intro
                  ? SizedBox(
                      key: const ValueKey('mascot'),
                      width: size * .62,
                      height: size * .62,
                      child: FittedBox(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const BlinkMascot(size: 120),
                            Transform.translate(
                              offset: const Offset(0, -6),
                              child: DefaultTextStyle.merge(
                                style: const TextStyle(fontSize: 30),
                                child: Text(
                                  remaining(leftMs),
                                  style: TextStyle(
                                    fontSize: 30,
                                    fontWeight: FontWeight.w300,
                                    letterSpacing: -1.2,
                                    color: foreground,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : Container(
                      key: const ValueKey('disc'),
                      width: size * .616 * scale,
                      height: size * .616 * scale,
                      decoration: BoxDecoration(
                        color: highlight,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: FittedBox(
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: time,
                        ),
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
    final slide = settings.endBreakEnabled
        ? SlideToEnd(
            label: fraction < 0.5
                ? 'Slide to cancel break'
                : 'Slide to end break',
            foreground: foreground,
            background: background,
            enabled: !closing,
            onEnd: () => onPressed(OverlayButton.end),
          )
        : null;
    final end = session.endTime;
    final meta = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: SizedBox(
            height: 4,
            child: ColoredBox(
              color: foreground.withValues(alpha: .1),
              child: FractionallySizedBox(
                alignment: AlignmentDirectional.centerStart,
                widthFactor: fraction.clamp(0.0, 1.0),
                child: ColoredBox(color: highlight),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        DefaultTextStyle.merge(
          style: TextStyle(
            fontSize: 12.5,
            color: foreground.withValues(alpha: .6),
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('${remaining(leftMs)} left'),
              if (end != null)
                Text(
                  'Ends at ${end.hour.toString().padLeft(2, '0')}:'
                  '${end.minute.toString().padLeft(2, '0')}',
                ),
            ],
          ),
        ),
      ],
    );
    final pad = MediaQuery.paddingOf(context);
    return Material(
      type: MaterialType.transparency,
      child: landscape
          ? Padding(
              padding: EdgeInsets.fromLTRB(
                26 + pad.left,
                16 + pad.top,
                16 + pad.right,
                16 + pad.bottom,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  LayoutBuilder(
                    builder: (context, c) =>
                        Center(child: ring(math.min(288, c.maxHeight))),
                  ),
                  const SizedBox(width: 28),
                  // One centred group. Long words scroll on their own (with
                  // fading edges); the cue, the progress with the end time
                  // and the slider stay pinned and always in view.
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (!cramped) ...[kicker, const SizedBox(height: 4)],
                        Flexible(
                          child: BreakWords(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                title,
                                const SizedBox(height: 10),
                                message,
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        meta,
                        if (slide != null) ...[
                          const SizedBox(height: 16),
                          slide,
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            )
          : Padding(
              padding: EdgeInsets.fromLTRB(
                16,
                pad.top + 26,
                16,
                16 + pad.bottom,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  // What is left under the title is shared 3 : 2 between
                  // the ring (at most 250) and the message; a long message
                  // scrolls in its share with fading edges, so the ring and
                  // the slider never move and nothing overflows.
                  child: Column(
                    children: [
                      Expanded(
                        child: Column(
                          children: [
                            kicker,
                            const SizedBox(height: 6),
                            title,
                            const SizedBox(height: 22),
                            Flexible(
                              flex: 3,
                              child: LayoutBuilder(
                                builder: (context, c) => ring(
                                  math.min(
                                    250,
                                    math.min(c.maxWidth, c.maxHeight),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 14),
                            Flexible(
                              flex: 2,
                              child: BreakWords(child: message),
                            ),
                            if (slide != null) const SizedBox(height: 12),
                          ],
                        ),
                      ),
                      ?slide,
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({required this.left, required this.lit, required this.tick});

  final double left;
  final Color lit;
  final Color tick;

  static const _n = 60;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 280;
    final c = size.center(Offset.zero);
    final on = (left * _n).ceil();
    final paint = Paint()..strokeCap = StrokeCap.round;
    for (var i = 0; i < _n; i++) {
      final a = (-90 + 360 * i / _n) * math.pi / 180;
      final d = Offset(math.cos(a), math.sin(a));
      // Ticks go out from the start, so the lit run drains clockwise.
      final isLit = i >= _n - on;
      paint
        ..color = isLit ? lit : tick
        ..strokeWidth = (isLit ? 3 : 2) * s;
      canvas.drawLine(c + d * 112 * s, c + d * 128 * s, paint);
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.left != left || old.lit != lit || old.tick != tick;
}

/// Slide to end: the knob follows the finger, commits past 85 percent or
/// on a fast fling, and springs home otherwise. TalkBack taps it.
class SlideToEnd extends StatefulWidget {
  const SlideToEnd({
    required this.label,
    required this.foreground,
    required this.background,
    required this.onEnd,
    this.enabled = true,
    super.key,
  });

  final String label;
  final Color foreground;
  final Color background;
  final VoidCallback onEnd;
  final bool enabled;

  @override
  State<SlideToEnd> createState() => _SlideToEndState();
}

class _SlideToEndState extends State<SlideToEnd>
    with SingleTickerProviderStateMixin {
  late final AnimationController _home = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 260),
  )..addListener(() => setState(() => _x = _from * (1 - _home.value)));
  double _x = 0;
  double _from = 0;
  bool _done = false;

  @override
  void dispose() {
    _home.dispose();
    super.dispose();
  }

  void _commit() {
    if (_done || !widget.enabled) return;
    _done = true;
    HapticFeedback.mediumImpact();
    widget.onEnd();
  }

  @override
  Widget build(BuildContext context) {
    final fg = widget.foreground;
    return Semantics(
      container: true,
      button: true,
      enabled: widget.enabled,
      label: widget.label,
      onTap: widget.enabled ? _commit : null,
      excludeSemantics: true,
      child: LayoutBuilder(
        builder: (context, c) {
          final travel = c.maxWidth - 62;
          return GestureDetector(
            onHorizontalDragStart: (_) => _home.stop(),
            onHorizontalDragUpdate: widget.enabled && !_done
                ? (d) => setState(() {
                    final next = _x + d.delta.dx;
                    // Rubber band past the start.
                    _x = next < 0 ? next / 3 : math.min(next, travel);
                  })
                : null,
            onHorizontalDragEnd: (d) {
              if (_x >= travel * .85 || d.velocity.pixelsPerSecond.dx > 900) {
                setState(() => _x = travel);
                _commit();
                return;
              }
              _from = _x;
              _home.forward(from: 0);
            },
            child: Container(
              height: 62,
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: fg.withValues(alpha: .1),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: fg.withValues(alpha: .14),
                  width: context.hairline,
                ),
              ),
              child: Stack(
                alignment: Alignment.centerLeft,
                children: [
                  Center(
                    child: Opacity(
                      opacity: (.75 * (1 - _x / travel)).clamp(0, .75),
                      child: Text(
                        widget.label,
                        style: TextStyle(fontSize: 14.5, color: fg),
                      ),
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: Padding(
                      padding: const EdgeInsets.only(right: 16),
                      child: Icon(
                        Icons.keyboard_double_arrow_right,
                        size: 20,
                        color: fg.withValues(alpha: .5),
                      ),
                    ),
                  ),
                  Transform.translate(
                    offset: Offset(_x, 0),
                    child: Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        color: fg,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.arrow_forward,
                        size: 20,
                        color: widget.background,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _AnimatedCard extends StatelessWidget {
  const _AnimatedCard({required this.closing, required this.child});

  final bool closing;
  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: closing ? 0 : 1),
    duration: const Duration(milliseconds: 500),
    curve: breakCurve,
    builder: (context, t, child) => Opacity(
      opacity: t,
      // Enters from 20 dp above; leaves rising 20 dp.
      child: Transform.translate(
        offset: Offset(0, -20 * (1 - t)),
        child: child,
      ),
    ),
    child: child,
  );
}

class BreakCard extends StatelessWidget {
  const BreakCard({
    required this.session,
    required this.settings,
    required this.now,
    required this.closing,
    required this.onPressed,
    super.key,
  });

  final BreakSession session;
  final Settings settings;
  final DateTime now;
  final bool closing;
  final ValueChanged<OverlayButton> onPressed;

  @override
  Widget build(BuildContext context) {
    final background = parseHex(settings.backgroundColor)!;
    final foreground = parseHex(settings.textColor)!;
    final highlight = Color(settings.highlightColor.argb);
    final (fraction, leftMs) = breakProgress(session, now);
    return Material(
      color: background,
      shape: squircle(
        BlinkRadii.card,
        side: BorderSide(
          color: foreground.withValues(alpha: .12),
          width: context.hairline,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: TweenAnimationBuilder<double>(
          // Content fades in over 0.8 s after 0.5 s (Study Table 6.5).
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 1300),
          curve: const Interval(500 / 1300, 1),
          builder: (context, t, child) => Opacity(opacity: t, child: child),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      settings.breakTitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 20,
                        letterSpacing: -.4,
                        color: foreground,
                      ),
                    ),
                  ),
                  Semantics(
                    label: 'Time remaining',
                    liveRegion: true,
                    value: '${(leftMs / 60000).ceil()} minutes',
                    excludeSemantics: true,
                    child: Text(
                      remaining(leftMs),
                      style: TextStyle(
                        fontSize: 40,
                        fontWeight: FontWeight.w300,
                        letterSpacing: -1.8,
                        color: foreground,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.only(top: 6, bottom: 16),
                child: Text(
                  settings.breakMessage,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.5,
                    height: 1.5,
                    color: foreground.withValues(alpha: .7),
                  ),
                ),
              ),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: SizedBox(
                  height: 4,
                  child: ColoredBox(
                    color: foreground.withValues(alpha: .1),
                    child: FractionallySizedBox(
                      alignment: AlignmentDirectional.centerStart,
                      widthFactor: fraction.clamp(0.0, 1.0),
                      child: ColoredBox(color: highlight),
                    ),
                  ),
                ),
              ),
              if (settings.endBreakEnabled) ...[
                const SizedBox(height: 16),
                Semantics(
                  container: true,
                  button: true,
                  enabled: !closing,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: closing ? null : () => onPressed(OverlayButton.end),
                    child: Container(
                      height: 44,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: foreground.withValues(alpha: .09),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        fraction < 0.5 ? 'Cancel break' : 'End break',
                        style: TextStyle(fontSize: 13.5, color: foreground),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// The break's words when they may not fit: they scroll on their own and
/// fade out at an edge that has more beyond it, so the time left and the
/// slider around them stay put. Short words take only their own height.
class BreakWords extends StatefulWidget {
  const BreakWords({required this.child, super.key});

  final Widget child;

  @override
  State<BreakWords> createState() => _BreakWordsState();
}

class _BreakWordsState extends State<BreakWords> {
  final ScrollController _scroll = ScrollController();
  bool _above = false;
  bool _below = false;

  @override
  void initState() {
    super.initState();
    // Scroll notifications do not report the first layout: check after it.
    WidgetsBinding.instance.addPostFrameCallback((_) => _check());
  }

  @override
  void didUpdateWidget(BreakWords oldWidget) {
    super.didUpdateWidget(oldWidget);
    WidgetsBinding.instance.addPostFrameCallback((_) => _check());
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _check() {
    if (!mounted || !_scroll.hasClients) return;
    final m = _scroll.position;
    if (!m.hasContentDimensions) return;
    final above = m.extentBefore > 0.5;
    final below = m.extentAfter > 0.5;
    if (above == _above && below == _below) return;
    setState(() {
      _above = above;
      _below = below;
    });
  }

  bool _changed(Notification _) {
    // Metrics arrive during layout: apply them after this frame.
    WidgetsBinding.instance.addPostFrameCallback((_) => _check());
    return false;
  }

  @override
  Widget build(BuildContext context) {
    const fade = 24.0;
    return NotificationListener<ScrollMetricsNotification>(
      onNotification: _changed,
      child: NotificationListener<ScrollNotification>(
        onNotification: _changed,
        child: LayoutBuilder(
          builder: (context, c) {
            final h = c.maxHeight.isFinite ? c.maxHeight : 0.0;
            final stop = h == 0 ? 0.0 : (fade / h).clamp(0.0, 0.5);
            return ShaderMask(
              blendMode: BlendMode.dstIn,
              shaderCallback: (rect) => LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  _above ? const Color(0x00000000) : const Color(0xFF000000),
                  const Color(0xFF000000),
                  const Color(0xFF000000),
                  _below ? const Color(0x00000000) : const Color(0xFF000000),
                ],
                stops: [0, stop, 1 - stop, 1],
              ).createShader(rect),
              child: SingleChildScrollView(
                controller: _scroll,
                // Clamped: no glow or stretch inside the break.
                physics: const ClampingScrollPhysics(),
                child: widget.child,
              ),
            );
          },
        ),
      ),
    );
  }
}
