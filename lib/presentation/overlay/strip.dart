import 'package:material_ui/material_ui.dart';

import '../../application/engine_commands.dart';
import '../../domain/break_state.dart';
import '../../domain/formatting.dart';
import '../../domain/settings.dart';
import '../theme.dart';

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
    final highlight = Color(settings.highlightColor.argb);
    final onHighlight = Color(settings.highlightColor.onArgb);
    final elapsedMs = now.difference(session.phaseStartedAt).inMilliseconds;
    final graceMs = BreakSession.grace.inMilliseconds;
    final totalMs = BreakSession.stripTotal.inMilliseconds;
    final countdown = elapsedMs >= graceMs;
    final secondsLeft = ((totalMs - elapsedMs) / 1000).ceil().clamp(0, 60);
    final fill = countdown
        ? ((elapsedMs - graceMs) / (totalMs - graceMs)).clamp(0.0, 1.0)
        : 0.0;

    Widget button(String label, OverlayButton b, {bool main = false}) =>
        Expanded(
          child: Semantics(
            container: true,
            button: true,
            enabled: !closing,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: closing ? null : () => onPressed(b),
              child: Container(
                height: 42,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: main ? foreground : foreground.withValues(alpha: .09),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: main ? FontWeight.w500 : FontWeight.w400,
                    color: main ? background : foreground,
                  ),
                ),
              ),
            ),
          ),
        );

    return Align(
      alignment: Alignment.topCenter,
      child: _Entrance(
        closing: closing,
        child: Material(
          color: background,
          borderRadius: BorderRadius.circular(30),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(2, 2, 4, 0),
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: highlight,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.visibility,
                              size: 22,
                              color: onHighlight,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  countdown
                                      ? 'Break starting in ${secondsLeft}s...'
                                      : 'Start your break when ready...',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w500,
                                    color: foreground,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  sinceLastBreak(
                                    session.timeSinceLastBreakSeconds,
                                  ),
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: foreground.withValues(alpha: .6),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        button('Start', OverlayButton.start, main: true),
                        if (session.showSnooze) ...[
                          const SizedBox(width: 8),
                          button('Snooze', OverlayButton.snooze),
                        ],
                        if (session.showSkip) ...[
                          const SizedBox(width: 8),
                          button('Skip', OverlayButton.skip),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: 3,
                child: ColoredBox(
                  color: foreground.withValues(alpha: .08),
                  child: FractionallySizedBox(
                    alignment: AlignmentDirectional.centerStart,
                    widthFactor: fill,
                    child: ColoredBox(color: highlight),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Fade, scale from 0.95 and a 10 dp slide: 300 ms in, 200 ms out.
class _Entrance extends StatelessWidget {
  const _Entrance({required this.closing, required this.child});

  final bool closing;
  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: closing ? 0 : 1),
    duration: Duration(milliseconds: closing ? 200 : 300),
    curve: Curves.easeOut,
    builder: (context, t, child) => Opacity(
      opacity: t,
      child: Transform.translate(
        offset: Offset(0, 10 * (1 - t)),
        child: Transform.scale(scale: 0.95 + 0.05 * t, child: child),
      ),
    ),
    child: child,
  );
}
