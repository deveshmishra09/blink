import 'package:material_ui/material_ui.dart';

import '../../application/engine_commands.dart';
import '../../domain/break_state.dart';
import '../../domain/formatting.dart';
import '../../domain/settings.dart';
import '../theme.dart';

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
    final card = Center(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 500),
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
    );
    if (!fullScreen) return card;
    return Stack(
      fit: StackFit.expand,
      children: [
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: closing ? 0 : settings.backdropOpacity),
          // The backdrop fades after the card on close (300 ms delay).
          duration: const Duration(milliseconds: 500),
          curve: closing ? const Interval(0.6, 1) : Curves.linear,
          builder: (context, opacity, _) => ColoredBox(
            color: backdropColor(background).withValues(alpha: opacity),
          ),
        ),
        card,
      ],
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
    final end = session.endTime!;
    final start = session.phaseStartedAt;
    final at = session.pausedAt ?? now;
    final totalMs = end.difference(start).inMilliseconds;
    final leftMs = end.difference(at).inMilliseconds.clamp(0, totalMs);
    final fraction = totalMs == 0 ? 1.0 : 1 - leftMs / totalMs;
    final text = Theme.of(context).textTheme;

    return Material(
      color: background,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(24),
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
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      settings.breakTitle,
                      style: text.headlineMedium?.copyWith(
                        fontSize: 30,
                        fontWeight: FontWeight.w600,
                        color: foreground,
                      ),
                    ),
                  ),
                  if (settings.endBreakEnabled)
                    OutlinedButton(
                      onPressed: closing
                          ? null
                          : () => onPressed(OverlayButton.end),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: foreground,
                        side: BorderSide(
                          color: foreground.withValues(alpha: 0.6),
                        ),
                      ),
                      child: Text(
                        fraction < 0.5 ? 'Cancel Break' : 'End Break',
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                settings.breakMessage,
                style: text.bodyLarge?.copyWith(
                  fontSize: 18,
                  fontWeight: FontWeight.w500,
                  color: foreground.withValues(alpha: 0.8),
                ),
              ),
              const SizedBox(height: 24),
              Semantics(
                label: 'Time remaining',
                liveRegion: true,
                // Announced as minutes so TalkBack speaks once a minute.
                value: '${(leftMs / 60000).ceil()} minutes',
                excludeSemantics: true,
                child: Text(
                  remaining(leftMs),
                  textAlign: TextAlign.end,
                  style: text.titleMedium?.copyWith(
                    color: foreground.withValues(alpha: 0.6),
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: SizedBox(
                  height: 8,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      ColoredBox(color: Colors.white.withValues(alpha: 0.2)),
                      FractionallySizedBox(
                        alignment: AlignmentDirectional.centerStart,
                        widthFactor: fraction.clamp(0.0, 1.0),
                        child: ColoredBox(color: foreground),
                      ),
                    ],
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
