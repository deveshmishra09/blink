import 'package:flutter/physics.dart';
import 'package:material_ui/material_ui.dart';

import 'models/premium_progress_stepper_style.dart';

// Vendored from portal_labs (see ../README.md): the indicator of
// premium_progress_stepper.dart only (no actions, no bounce buttons).

/// A premium progress indicator that can be used independently of the stepper actions.
/// Ideal for placing at the top of a [PageView] or in an [AppBar].
class PremiumProgressIndicator extends StatefulWidget {
  /// Creates a [PremiumProgressIndicator] with the given parameters.
  const PremiumProgressIndicator({
    super.key,
    required this.totalSteps,
    required this.currentStep,
    this.style = const PremiumProgressStepperStyle(),
  });

  /// Total number of steps in the sequence.
  final int totalSteps;

  /// The index of the current active step (0-indexed).
  final int currentStep;

  /// Visual configuration for the indicator.
  final PremiumProgressStepperStyle style;

  @override
  State<PremiumProgressIndicator> createState() =>
      _PremiumProgressIndicatorState();
}

class _PremiumProgressIndicatorState extends State<PremiumProgressIndicator>
    with SingleTickerProviderStateMixin {
  late AnimationController _indicatorController;

  @override
  void initState() {
    super.initState();
    _indicatorController = AnimationController.unbounded(
      vsync: this,
      value: widget.currentStep.toDouble(),
    );
  }

  @override
  void didUpdateWidget(PremiumProgressIndicator oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentStep != widget.currentStep) {
      // Blink: no spring with animations disabled.
      if (MediaQuery.disableAnimationsOf(context)) {
        _indicatorController.value = widget.currentStep.toDouble();
        return;
      }
      final simulation = SpringSimulation(
        SpringDescription(
          mass: widget.style.springMass,
          stiffness: widget.style.springStiffness,
          damping: widget.style.springDamping,
        ),
        _indicatorController.value,
        widget.currentStep.toDouble(),
        0,
      );
      _indicatorController.animateWith(simulation);
    }
  }

  @override
  void dispose() {
    _indicatorController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _indicatorController,
      builder: (context, child) {
        return CustomPaint(
          size: Size(
            (widget.totalSteps - 1) * widget.style.stepSpacing +
                widget.style.indicatorHeight,
            widget.style.indicatorHeight,
          ),
          painter: _StepperPainter(
            progress: _indicatorController.value,
            totalSteps: widget.totalSteps,
            style: widget.style,
          ),
        );
      },
    );
  }
}

class _StepperPainter extends CustomPainter {
  _StepperPainter({
    required this.progress,
    required this.totalSteps,
    required this.style,
  });

  final double progress;
  final int totalSteps;
  final PremiumProgressStepperStyle style;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..isAntiAlias = true;
    final double radius = style.indicatorHeight / 2;
    final double centerY = size.height / 2;

    // Draw background dots
    paint.color = style.inactiveColor;
    for (int i = 0; i < totalSteps; i++) {
      final double x = radius + i * style.stepSpacing;
      canvas.drawCircle(Offset(x, centerY), style.dotSize / 2, paint);
    }

    // Draw stretching pill
    // The pill starts at the first dot and ends at the 'progress' position
    paint.color = style.activeColor;

    // We want a pill that covers from 0 to 'progress'
    // But it should look like it's connecting the dots.
    final double startX = radius;
    final double endX = radius + progress * style.stepSpacing;

    final Rect pillRect = Rect.fromLTRB(
      startX - radius,
      centerY - radius,
      endX + radius,
      centerY + radius,
    );

    canvas.drawRRect(
      RRect.fromRectAndRadius(pillRect, Radius.circular(radius)),
      paint,
    );

    // Draw white dots on active steps
    paint.color = style.dotColor;
    for (int i = 0; i < totalSteps; i++) {
      final double x = radius + i * style.stepSpacing;
      // Calculate how much the dot should be visible based on progress
      // If progress is at i, dotScale is 1.0. If progress is at i-1, dotScale is 0.0.
      final double dotScale = (progress - i + 1.0).clamp(0.0, 1.0);

      if (dotScale > 0) {
        canvas.drawCircle(
          Offset(x, centerY),
          (style.dotSize / 2) * dotScale,
          paint..color = style.dotColor.withValues(alpha: dotScale),
        );
      }
    }
  }

  @override
  bool shouldRepaint(_StepperPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.totalSteps != totalSteps;
}
