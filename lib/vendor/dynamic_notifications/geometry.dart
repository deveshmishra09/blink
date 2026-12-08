import 'dart:math' as math;
import 'dart:ui' show Color;

import 'package:flutter/physics.dart';

/// constants/notification.consts.ts — geometry in logical pixels. There is no island: the droplet is pulled out of the
/// top-centre edge of the screen (the island's shape becomes an unseen source just above the edge), and the card sits
/// below the status bar.
abstract final class N {
  static const sourceWidth = 126.0;
  static const sourceHeight = 37.33;
  static const cardMaxWidth = 396.0;
  static const cardHeight = 74.0;
  static const cardMargin = 16.0;

  /// the card's distance below the status bar
  static const cardGap = 12.0;
  static const dropSize = 52.0;
  static const neckWidth = 60.0;
  static const canvasPadding = 96.0;
  static const edgeMargin = 10.0;
  static const gooStrength = 0.62;
  static const gooBlurMin = 5.0;
  static const gooBlurMax = 20.0;
  static const gooGain = 22.0;
  static const gooThreshold = 0.43;
  static const gooInsetRatio = 0.26;
  static const dropGrowSpan = 0.7;
  static const dropGrowPower = 1.25;
  static const dropStretch = 0.38;
  static const exitAnticipationVelocity = 2.0;
  static const neckBreak = 0.82;
  static const neckRise = 1.6;
  static const neckFall = 1.4;
  static const contentMinScale = 0.88;
  static const blurIntensity = 64.0;
  static const shadowDy = 10.0;
  static const shadowBlur = 14.0;
  static const enterExpandDelay = Duration(milliseconds: 340);
  static const enterRevealDelay = Duration(milliseconds: 560);
  static const exitCollapseDelay = Duration(milliseconds: 100);
  static const exitDropDelay = Duration(milliseconds: 280);
  static const autoDismiss = Duration(milliseconds: 3600);
  static const swipeDistance = -18.0;
  static const swipeVelocity = -420.0;
}

/// conf/palette.ts.
abstract final class Palette {
  static const card = Color(0xFFFFFFFF);
  static const accent = Color(0xFF2F9BFF);
  static const message = Color(0xFF77787D);
  static const avatar = Color(0xFFE8E9EB);
  static const shadow = Color(0x3310131C); // rgba(16, 19, 28, 0.20)
}

/// Reanimated's duration-based spring ({ duration, dampingRatio }) as a SpringDescription: the natural frequency is
/// set so one undamped period equals the duration (stiffness = (2π / T)², unit mass).
SpringDescription durationSpring(int ms, double dampingRatio) {
  final omega = 2 * math.pi / (ms / 1000);
  return SpringDescription.withDampingRatio(
    mass: 1,
    stiffness: omega * omega,
    ratio: dampingRatio,
  );
}

/// conf/springs.ts.
abstract final class Springs {
  static final drop = durationSpring(1150, 0.82);
  static final expand = durationSpring(1000, 0.8);
  static final reveal = durationSpring(700, 1);
  static final collapse = durationSpring(
    660,
    0.92,
  ); // started with exitAnticipationVelocity
  static final back = durationSpring(1150, 0.9);
  static final fade = durationSpring(360, 1);
  static final drag = durationSpring(560, 0.7);
}

double clamp(double v, double lo, double hi) => math.min(math.max(v, lo), hi);

double mix(double progress, double from, double to) =>
    from + (to - from) * progress;

double easeOutPower(double progress, double power) =>
    1 - math.pow(1 - clamp(progress, 0, 1), power).toDouble();

/// A bump that rises from 0, peaks at rise / (rise + fall), and falls back to 0 at 1: the neck's thickness.
double neckProfile(double progress, double rise, double fall) {
  final t = clamp(progress, 0, 1);
  if (t <= 0 || t >= 1) return 0;
  final peak = rise / (rise + fall);
  final normal = math.pow(peak, rise) * math.pow(1 - peak, fall);
  return (math.pow(t, rise) * math.pow(1 - t, fall)) / normal;
}

/// helpers/get-notification-layout.ts, with the source just above the top edge and the card below the status bar.
class NotificationLayout {
  NotificationLayout({
    required this.width,
    required double insetTop,
    double? cardWidth,
    double? cardHeight,
    double? cardRadius,
    double? gap,
  }) : centerX = width / 2,
       cardWidth =
           cardWidth ?? math.min(width - N.cardMargin * 2, N.cardMaxWidth),
       cardHeight = cardHeight ?? N.cardHeight,
       cardRadius = cardRadius ?? (cardHeight ?? N.cardHeight) / 2,
       cardTop = insetTop + (gap ?? N.cardGap);

  final double width;
  final double centerX;
  final double sourceWidth = N.sourceWidth;
  final double sourceHeight = N.sourceHeight;
  final double sourceTop = -N.sourceHeight;
  final double sourceBottom = 0;
  final double sourceRadius = N.sourceHeight / 2;
  final double cardWidth;
  final double cardHeight;
  final double cardRadius;
  final double cardTop;
  double get cardLeft => (width - cardWidth) / 2;
  double get cardCenterY => cardTop + cardHeight / 2;
  final double dropSize = N.dropSize;
  final double neckWidth = N.neckWidth;
  double get canvasHeight => cardTop + cardHeight + N.canvasPadding;
}

/// interfaces/notification-geometry.interface.ts.
class NotificationGeometry {
  const NotificationGeometry({
    required this.x,
    required this.y,
    required this.width,
    required this.height,
    required this.radius,
    required this.neckX,
    required this.neckY,
    required this.neckWidth,
    required this.neckHeight,
    required this.neckRadius,
    required this.shadowOpacity,
    required this.offsetY,
    required this.widthRatio,
  });

  final double x,
      y,
      width,
      height,
      radius,
      neckX,
      neckY,
      neckWidth,
      neckHeight,
      neckRadius,
      shadowOpacity,
      offsetY,
      widthRatio;
}

/// core/build-notification-geometry.ts. drop 0 → 1 grows a droplet out of the top edge and carries it down to the
/// card's centre (stretched while the neck still joins them); expand 0 → 1 morphs the droplet into the card.
NotificationGeometry notificationGeometry(
  double drop,
  double expand,
  NotificationLayout layout,
) {
  final grow = easeOutPower(
    clamp(drop / N.dropGrowSpan, 0, 1),
    N.dropGrowPower,
  );
  final neck = neckProfile(drop / N.neckBreak, N.neckRise, N.neckFall);
  final stretch = 1 + N.dropStretch * neck;
  final droplet = layout.dropSize * grow;

  final width = math.min(
    mix(expand, droplet / stretch, layout.cardWidth),
    layout.width - N.edgeMargin * 2,
  );
  final height = mix(expand, droplet * stretch, layout.cardHeight);
  final radius = math.min(
    mix(expand, droplet * 0.5, layout.cardRadius),
    math.min(width, height) / 2,
  );

  final originY = layout.sourceBottom - layout.sourceHeight * 0.34;
  final centerY = mix(drop, originY, layout.cardCenterY);
  final neckWidth = math.min(layout.neckWidth, width) * neck;
  final neckY = layout.sourceBottom - layout.sourceHeight * 0.5;

  return NotificationGeometry(
    x: layout.centerX - width / 2,
    y: centerY - height / 2,
    width: width,
    height: height,
    radius: radius,
    neckX: layout.centerX - neckWidth / 2,
    neckY: neckY,
    neckWidth: neckWidth,
    neckHeight: math.max(centerY - neckY, 0),
    neckRadius: neckWidth / 2,
    shadowOpacity: clamp(expand, 0, 1),
    offsetY: centerY - layout.cardCenterY,
    widthRatio: layout.cardWidth > 0 ? width / layout.cardWidth : 0,
  );
}

/// core/build-goo-matrix.ts: alpha × gain, pulled down by gain × threshold (Flutter's translation is in 0..255), so a
/// blurred edge snaps back to a hard edge and blobs that touch melt together.
List<double> gooMatrix(double gain, double threshold) => [
  1,
  0,
  0,
  0,
  0,
  0,
  1,
  0,
  0,
  0,
  0,
  0,
  1,
  0,
  0,
  0,
  0,
  0,
  gain,
  -gain * threshold * 255,
];
