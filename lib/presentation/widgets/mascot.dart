import 'package:material_ui/material_ui.dart';

/// Which mascot to draw.
enum MascotPose {
  /// The 7.6 s loop: fades in, blinks, looks around, blinks again.
  blinking,

  /// Eyes open (the strip, the app icon).
  awake,

  /// Eyes closed (Home while breaks are disabled).
  asleep,
}

/// Blink's mascot. The art is cut out with solid eyes, so it sits on a
/// light card as well as a dark one; under Reduce Motion the loop shows
/// the awake still.
class BlinkMascot extends StatelessWidget {
  const BlinkMascot({
    super.key,
    this.pose = MascotPose.blinking,
    required this.size,
    this.semanticLabel,
  });

  final MascotPose pose;
  final double size;
  final String? semanticLabel;

  static const _assets = {
    MascotPose.blinking: 'assets/mascot/blink.webp',
    MascotPose.awake: 'assets/mascot/awake.png',
    MascotPose.asleep: 'assets/mascot/asleep.png',
  };

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    final p = still && pose == MascotPose.blinking ? MascotPose.awake : pose;
    return Image.asset(
      _assets[p]!,
      width: size,
      height: size,
      fit: BoxFit.contain,
      gaplessPlayback: true,
      semanticLabel: semanticLabel,
      excludeFromSemantics: semanticLabel == null,
    );
  }
}

/// The night stage the mascot stands on in the dark theme: a deep violet
/// glow fading to near-black. Null in the light theme, where the card
/// stays plain.
Gradient? mascotStage(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? const RadialGradient(
        center: Alignment(0, .1),
        radius: .9,
        colors: [Color(0xFF1A1426), Color(0xFF0B0A10)],
        stops: [0, .7],
      )
    : null;
