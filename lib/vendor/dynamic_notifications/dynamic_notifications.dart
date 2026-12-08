import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/physics.dart';
import 'package:flutter/widgets.dart';

import 'geometry.dart';

/// Vendored from carryover-flutter's dynamic_notifications (a port of
/// expo-dynamic-notifications, MIT, see LICENSE); Blink's changes are listed
/// in README.md.
///
/// interfaces/dynamic-notification.interface.ts. [duration] overrides the host's lifetime; `null` keeps it up until
/// it is dismissed; [DynamicNotification.hostDuration] (the default) uses the host's. [builder] replaces the body.
class DynamicNotification {
  const DynamicNotification({
    this.id,
    required this.title,
    this.message,
    this.avatar,
    this.icon,
    this.accent,
    this.duration = hostDuration,
    this.onPress,
    this.builder,
    this.height,
    this.dismissible = true,
  });

  /// "not set": the host's duration applies (the original's `undefined`).
  static const hostDuration = Duration(microseconds: -1);

  final String? id;
  final String title;
  final String? message;
  final String? avatar;
  final IconData? icon;
  final Color? accent;
  final Duration? duration;
  final VoidCallback? onPress;
  final Widget Function(BuildContext context, DynamicNotification notification)?
  builder;

  /// Blink: this notification's card height, in place of the host's.
  final double? height;

  /// Blink: false keeps it up against taps and swipes; only [DynamicNotificationsController.dismiss] closes it.
  final bool dismissible;
}

/// What `DynamicNotifications.of(context)` hands out.
abstract interface class DynamicNotificationsController {
  /// Show a notification; one already up leaves first and this one follows.
  void trigger(DynamicNotification notification);

  /// Send the current notification back up into the top edge (and drop anything queued).
  void dismiss();

  DynamicNotification? get notification;
  bool get isVisible;
}

/// components/dynamic-notifications/root.tsx: wrap the app once; the overlay draws above [child]. Trigger from
/// anywhere below with `DynamicNotifications.of(context).trigger(...)`.
///
/// There is no island: the card is pulled out of the top-centre edge of the window, in its own colour, and settles
/// [gap] below the top inset. The card is at most 396 wide and centred, so it suits a phone in either orientation, a
/// tablet and a desktop window alike.
class DynamicNotifications extends StatefulWidget {
  const DynamicNotifications({
    super.key,
    required this.child,
    this.strength = N.gooStrength,
    this.blur,
    this.gain = N.gooGain,
    this.threshold = N.gooThreshold,
    this.cardWidth,
    this.cardHeight,
    this.cardRadius,
    this.cardColor = Palette.card,
    this.shadowColor = Palette.shadow,
    this.accent = Palette.accent,
    this.gap,
    this.duration = N.autoDismiss,
    this.onDismiss,
  });

  final Widget child;
  final double strength;
  final double? blur;
  final double gain;
  final double threshold;
  final double? cardWidth;
  final double? cardHeight;
  final double? cardRadius;
  final Color cardColor;
  final Color shadowColor;
  final Color accent;
  final double? gap;
  final Duration? duration;
  final void Function(DynamicNotification notification)? onDismiss;

  /// hooks/use-dynamic-notifications.ts.
  /// Blink: the controller without depending on it, for callbacks; null
  /// outside a host.
  static DynamicNotificationsController? maybeOf(BuildContext context) =>
      (context.getElementForInheritedWidgetOfExactType<_Scope>()?.widget
              as _Scope?)
          ?.controller;

  static DynamicNotificationsController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<_Scope>();
    assert(
      scope != null,
      'DynamicNotifications.of() must be called inside DynamicNotifications.',
    );
    return scope!.controller;
  }

  @override
  State<DynamicNotifications> createState() => _DynamicNotificationsState();
}

class _Scope extends InheritedWidget {
  const _Scope({
    required this.controller,
    required this.revision,
    required super.child,
  });

  final DynamicNotificationsController controller;
  final int revision;

  @override
  bool updateShouldNotify(_Scope oldWidget) => revision != oldWidget.revision;
}

/// hooks/use-notification-timeline.ts. Four animated values drive everything drawn:
///  drop    the droplet is pulled out of the top edge and falls to the card's place
///  expand  the droplet becomes the card
///  reveal  the content fades in, comes into focus and scales up
///  dragY   the card follows a swipe
/// A notification triggered while one shows is queued: the current one leaves first.
class _DynamicNotificationsState extends State<DynamicNotifications>
    with TickerProviderStateMixin
    implements DynamicNotificationsController {
  late final _drop = AnimationController.unbounded(vsync: this);
  late final _expand = AnimationController.unbounded(vsync: this);
  late final _reveal = AnimationController.unbounded(vsync: this);
  late final _dragY = AnimationController.unbounded(vsync: this);
  late final _motion = Listenable.merge([_drop, _expand, _reveal, _dragY]);

  DynamicNotification? _notification;
  bool _visible = false;
  int _revision = 0;

  DynamicNotification? _current;
  DynamicNotification? _queued;
  bool _exiting = false;
  Timer? _timer;
  final _delays = <AnimationController, Timer>{};

  bool get _still =>
      mounted && (MediaQuery.maybeDisableAnimationsOf(context) ?? false);

  @override
  DynamicNotification? get notification => _notification;

  @override
  bool get isVisible => _visible;

  /// Reanimated's `value = withDelay(ms, withSpring(...))`: the value stops where it is, waits, then springs.
  void _to(
    AnimationController c,
    double target,
    SpringDescription spring, {
    Duration delay = Duration.zero,
    double velocity = 0,
    VoidCallback? onFinished,
  }) {
    _delays.remove(c)?.cancel();
    c.stop();
    void run() {
      c
          .animateWith(
            SpringSimulation(
              spring,
              c.value,
              target,
              velocity,
              tolerance: const Tolerance(distance: 0.0005),
            ),
          )
          .orCancel
          .then((_) => onFinished?.call(), onError: (_) {});
    }

    if (delay == Duration.zero) {
      run();
    } else {
      _delays[c] = Timer(delay, run);
    }
  }

  void _enter(DynamicNotification next) {
    _timer?.cancel();
    for (final t in _delays.values) {
      t.cancel();
    }
    _delays.clear();
    _current = next;
    _exiting = false;
    for (final c in [_drop, _expand, _reveal, _dragY]) {
      c.stop();
      c.value = 0;
    }
    setState(() {
      _notification = next;
      _visible = true;
      _revision++;
    });
    // Blink: with animations off the card appears and leaves at once.
    if (_still) {
      _drop.value = 1;
      _expand.value = 1;
      _reveal.value = 1;
    } else {
      _to(_drop, 1, Springs.drop);
      _to(_expand, 1, Springs.expand, delay: N.enterExpandDelay);
      _to(_reveal, 1, Springs.reveal, delay: N.enterRevealDelay);
    }
    final lifetime = identical(next.duration, DynamicNotification.hostDuration)
        ? widget.duration
        : next.duration;
    if (lifetime != null) _timer = Timer(N.enterRevealDelay + lifetime, _exit);
  }

  void _settle() {
    final dismissed = _current;
    final next = _queued;
    _current = null;
    _queued = null;
    _exiting = false;
    setState(() {
      _visible = false;
      _revision++;
    });
    if (next != null) {
      _enter(next);
    } else {
      setState(() => _notification = null);
    }
    if (dismissed != null) widget.onDismiss?.call(dismissed);
  }

  void _exit() {
    if (_current == null || _exiting) return;
    _exiting = true;
    _timer?.cancel();
    if (_still) {
      _settle();
      return;
    }
    _to(_reveal, 0, Springs.fade);
    _to(
      _expand,
      0,
      Springs.collapse,
      delay: N.exitCollapseDelay,
      velocity: N.exitAnticipationVelocity,
    );
    _to(_drop, 0, Springs.back, delay: N.exitDropDelay, onFinished: _settle);
  }

  @override
  void trigger(DynamicNotification next) {
    if (_current != null) {
      _queued = next;
      _exit();
      return;
    }
    _enter(next);
  }

  @override
  void dismiss() {
    _queued = null;
    _exit();
  }

  /// hooks/use-dismiss-gesture.ts: the card follows the finger (clamped −120…24); thrown up past −18 or faster than
  /// −420 per second it leaves, otherwise it springs back.
  void _drag(double dy) => _dragY.value = clamp(_dragY.value + dy, -120, 24);

  void _release(double velocity) {
    if (_dragY.value < N.swipeDistance || velocity < N.swipeVelocity) {
      dismiss();
    } else {
      _to(_dragY, 0, Springs.drag);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    for (final t in _delays.values) {
      t.cancel();
    }
    for (final c in [_drop, _expand, _reveal, _dragY]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final layout = NotificationLayout(
          width: constraints.maxWidth,
          insetTop: media.padding.top,
          cardWidth: widget.cardWidth,
          cardHeight: _notification?.height ?? widget.cardHeight,
          cardRadius: widget.cardRadius,
          gap: widget.gap,
        );
        final blur =
            widget.blur ??
            mix(clamp(widget.strength, 0, 1), N.gooBlurMin, N.gooBlurMax);
        return _Scope(
          controller: this,
          revision: _revision,
          child: Stack(
            children: [
              Positioned.fill(child: widget.child),
              // components/dynamic-notifications/overlay.tsx
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                height: layout.canvasHeight,
                child: _overlay(layout, blur),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _overlay(NotificationLayout layout, double blur) {
    final n = _notification;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        // the layers start _lift above the window, so the blur has room there and the liquid stays joined to the edge
        Positioned(
          left: 0,
          right: 0,
          top: -_lift,
          height: layout.canvasHeight + _lift,
          child: IgnorePointer(
            child: Stack(
              children: [
                Positioned.fill(
                  child: CustomPaint(painter: _ShadowPainter(this, layout)),
                ),
                Positioned.fill(
                  child: ImageFiltered(
                    imageFilter: ui.ImageFilter.compose(
                      outer: ColorFilter.matrix(
                        gooMatrix(widget.gain, widget.threshold),
                      ),
                      inner: ui.ImageFilter.blur(
                        sigmaX: blur,
                        sigmaY: blur,
                        tileMode: TileMode.decal,
                      ),
                    ),
                    child: CustomPaint(
                      painter: _GooPainter(this, layout, blur),
                    ),
                  ),
                ),
                // the alpha threshold leaves a stepped edge; the droplet itself is drawn again on top, anti-aliased
                Positioned.fill(
                  child: CustomPaint(painter: _DropletPainter(this, layout)),
                ),
              ],
            ),
          ),
        ),
        if (n != null) _content(n, layout),
      ],
    );
  }

  /// components/dynamic-notifications/content.tsx: the content rides the droplet, fades and comes into focus as it
  /// is revealed, overshoots slightly while the droplet is wider than the card. Swipe up to dismiss, tap to press.
  Widget _content(DynamicNotification n, NotificationLayout layout) {
    return Positioned(
      left: layout.cardLeft,
      top: layout.cardTop,
      width: layout.cardWidth,
      height: layout.cardHeight,
      child: AnimatedBuilder(
        animation: _motion,
        builder: (context, child) {
          final g = notificationGeometry(_drop.value, _expand.value, layout);
          final p = clamp(_reveal.value, 0, 1);
          final overshoot = clamp(g.widthRatio - 1, 0, 0.2);
          final scale = mix(p, N.contentMinScale, 1) + overshoot * p;
          // the blur over the content clears as it is revealed (expo-blur, intensity 64 → 0)
          final sigma = (1 - p) * N.blurIntensity / 4 * 0.577;
          return Transform.translate(
            offset: Offset(0, g.offsetY + _dragY.value),
            child: Transform.scale(
              scale: scale,
              child: Opacity(
                opacity: p,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(layout.cardRadius),
                  child: sigma > 0.05
                      ? ImageFiltered(
                          imageFilter: ui.ImageFilter.blur(
                            sigmaX: sigma,
                            sigmaY: sigma,
                          ),
                          child: child,
                        )
                      : child,
                ),
              ),
            ),
          );
        },
        child: IgnorePointer(
          ignoring: !_visible,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: n.dismissible
                ? () {
                    n.onPress?.call();
                    dismiss();
                  }
                : null,
            onVerticalDragUpdate: n.dismissible
                ? (d) => _drag(d.delta.dy)
                : null,
            onVerticalDragEnd: n.dismissible
                ? (d) => _release(d.velocity.pixelsPerSecond.dy)
                : null,
            onVerticalDragCancel: n.dismissible ? () => _release(0) : null,
            // Blink: announced when it appears.
            child: Semantics(
              liveRegion: true,
              container: true,
              child:
                  n.builder?.call(context, n) ??
                  NotificationBody(
                    notification: n,
                    accent: n.accent ?? widget.accent,
                  ),
            ),
          ),
        ),
      ),
    );
  }
}

const _lift = 64.0;

/// The card's shadow, fading in as it expands (Skia Shadow, shadowOnly: dy 10, sigma 14).
class _ShadowPainter extends CustomPainter {
  _ShadowPainter(this.state, this.layout) : super(repaint: state._motion);

  final _DynamicNotificationsState state;
  final NotificationLayout layout;

  @override
  void paint(Canvas canvas, Size size) {
    final g = notificationGeometry(
      state._drop.value,
      state._expand.value,
      layout,
    );
    if (g.width <= 0 || g.height <= 0 || g.shadowOpacity <= 0) return;
    final color = state.widget.shadowColor;
    final paint = Paint()
      ..color = color.withValues(alpha: color.a * g.shadowOpacity)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, N.shadowBlur);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(g.x, g.y + N.shadowDy + _lift, g.width, g.height),
        Radius.circular(g.radius),
      ),
      paint,
    );
  }

  @override
  bool shouldRepaint(_ShadowPainter old) => old.layout != layout;
}

/// components/dynamic-notifications/gooey.tsx: the source above the edge, the neck and the droplet in one layer that
/// is blurred and alpha-thresholded, so where they meet they melt into one shape and the droplet is pulled out of the
/// top edge like liquid.
class _GooPainter extends CustomPainter {
  _GooPainter(this.state, this.layout, this.blur)
    : super(repaint: state._motion);

  final _DynamicNotificationsState state;
  final NotificationLayout layout;
  final double blur;

  void _rect(
    Canvas canvas,
    Paint paint,
    double x,
    double y,
    double w,
    double h,
    double r,
  ) {
    if (w <= 0 || h <= 0) return;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(x, y + _lift, w, h),
        Radius.circular(r),
      ),
      paint,
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final g = notificationGeometry(
      state._drop.value,
      state._expand.value,
      layout,
    );
    final paint = Paint()..color = state.widget.cardColor;
    final inset = blur * N.gooInsetRatio;
    final sourceX = layout.centerX - layout.sourceWidth / 2;
    _rect(
      canvas,
      paint,
      sourceX + inset,
      layout.sourceTop + inset,
      layout.sourceWidth - inset * 2,
      layout.sourceHeight - inset * 2,
      math.max(layout.sourceRadius - inset, 0),
    );
    _rect(
      canvas,
      paint,
      g.neckX,
      g.neckY,
      g.neckWidth,
      g.neckHeight,
      g.neckRadius,
    );
    _rect(canvas, paint, g.x, g.y, g.width, g.height, g.radius);
  }

  @override
  bool shouldRepaint(_GooPainter old) =>
      old.layout != layout || old.blur != blur;
}

/// The droplet (the card, once expanded) with a smooth edge, over the gooey layer that joins it to the top edge.
class _DropletPainter extends CustomPainter {
  _DropletPainter(this.state, this.layout) : super(repaint: state._motion);

  final _DynamicNotificationsState state;
  final NotificationLayout layout;

  @override
  void paint(Canvas canvas, Size size) {
    final g = notificationGeometry(
      state._drop.value,
      state._expand.value,
      layout,
    );
    if (g.width <= 0 || g.height <= 0) return;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(g.x, g.y + _lift, g.width, g.height),
        Radius.circular(g.radius),
      ),
      Paint()..color = state.widget.cardColor,
    );
  }

  @override
  bool shouldRepaint(_DropletPainter old) => old.layout != layout;
}

/// components/ui/notification-body.tsx: avatar · title and message · symbol.
class NotificationBody extends StatelessWidget {
  const NotificationBody({
    super.key,
    required this.notification,
    required this.accent,
  });

  final DynamicNotification notification;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final n = notification;
    final avatar = n.avatar;
    return Padding(
      padding: const EdgeInsets.only(left: 13, right: 20),
      child: Row(
        children: [
          ClipOval(
            child: SizedBox(
              width: 46,
              height: 46,
              child: ColoredBox(
                color: Palette.avatar,
                child: avatar == null
                    ? null
                    : Image.network(
                        avatar,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => const SizedBox(),
                      ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  n.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: accent,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.35,
                  ),
                ),
                if (n.message != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 1),
                    child: Text(
                      n.message!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Palette.message,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        letterSpacing: -0.2,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (n.icon != null) ...[
            const SizedBox(width: 12),
            Icon(n.icon, size: 27, color: accent),
          ],
        ],
      ),
    );
  }
}
