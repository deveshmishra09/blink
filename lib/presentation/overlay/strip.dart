import 'package:material_ui/material_ui.dart';

import '../../application/engine_commands.dart';
import '../../domain/break_state.dart';
import '../../domain/formatting.dart';
import '../../domain/settings.dart';
import '../theme.dart';

/// Window width under which the strip stacks (OverlayController NARROW_DP).
const double narrowStripDp = 400;

/// The strip shown before a break (Study Table 6.4, PRD FR-OVL-3).
class BreakStrip extends StatelessWidget {
  const BreakStrip({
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
    final elapsedMs = now.difference(session.phaseStartedAt).inMilliseconds;
    final graceMs = BreakSession.grace.inMilliseconds;
    final totalMs = BreakSession.stripTotal.inMilliseconds;
    final countdown = elapsedMs >= graceMs;
    final secondsLeft = ((totalMs - elapsedMs) / 1000).ceil().clamp(0, 60);
    final fill = countdown
        ? ((elapsedMs - graceMs) / (totalMs - graceMs)).clamp(0.0, 1.0)
        : 0.0;
    final text = Theme.of(context).textTheme;

    final heading = Text(
      countdown
          ? 'Break starting in ${secondsLeft}s...'
          : 'Start your break when ready...',
      style: text.titleMedium?.copyWith(
        color: foreground,
        fontWeight: FontWeight.w600,
      ),
    );
    final subtitle = Text(
      sinceLastBreak(session.timeSinceLastBreakSeconds),
      style: text.bodySmall?.copyWith(color: foreground.withValues(alpha: 0.8)),
    );
    Widget button(String label, OverlayButton b) => OutlinedButton(
      onPressed: closing ? null : () => onPressed(b),
      style: OutlinedButton.styleFrom(
        foregroundColor: foreground,
        side: BorderSide(color: foreground.withValues(alpha: 0.6)),
        visualDensity: VisualDensity.compact,
      ),
      child: Text(label),
    );
    final buttons = [
      button('Start', OverlayButton.start),
      if (session.showSnooze) button('Snooze', OverlayButton.snooze),
      if (session.showSkip) button('Skip', OverlayButton.skip),
    ];

    return _Entrance(
      closing: closing,
      child: Material(
        color: background,
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            Positioned.fill(
              child: FractionallySizedBox(
                alignment: AlignmentDirectional.centerStart,
                widthFactor: fill,
                child: ColoredBox(color: foreground.withValues(alpha: 0.15)),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Builder(
                builder: (context) {
                  final texts = Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [heading, subtitle],
                  );
                  final row = Wrap(spacing: 8, children: buttons);
                  // In a window under 400 dp the buttons go under the text
                  // (FR-OVL-2); OverlayController sizes the window to match.
                  if (MediaQuery.sizeOf(context).width < narrowStripDp) {
                    return Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [texts, const SizedBox(height: 8), row],
                    );
                  }
                  return Row(
                    children: [
                      Expanded(child: texts),
                      const SizedBox(width: 12),
                      row,
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Opacity 0 to 1, scale 0.9 to 1, 10 dp slide, 300 ms; reversed on close.
class _Entrance extends StatelessWidget {
  const _Entrance({required this.closing, required this.child});

  final bool closing;
  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: closing ? 0 : 1),
    duration: const Duration(milliseconds: 300),
    curve: Curves.easeOut,
    builder: (context, t, child) => Opacity(
      opacity: t,
      child: Transform.translate(
        offset: Offset(0, 10 * (1 - t)),
        child: Transform.scale(scale: 0.9 + 0.1 * t, child: child),
      ),
    ),
    child: child,
  );
}
