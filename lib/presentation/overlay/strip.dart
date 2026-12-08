import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../application/engine_commands.dart';
import '../../domain/break_state.dart';
import '../../domain/formatting.dart';
import '../../domain/settings.dart';
import '../../vendor/dynamic_notifications/dynamic_notifications.dart';
import '../theme.dart';
import '../widgets/mascot.dart';

/// The reminder before a break (Study Table 6.4, PRD FR-OVL-3), as a card
/// pulled out of the top edge of the screen like liquid (dynamic
/// notifications, as Blink's toasts): the mascot, the time left, Start,
/// Snooze and Skip, and the countdown along the foot. It stays up until
/// the engine closes it; taps and swipes on the card do nothing, only its
/// buttons act. One layout in portrait and landscape.
class BreakStrip extends StatefulWidget {
  const BreakStrip({
    required this.session,
    required this.settings,
    required this.now,
    required this.closing,
    required this.onPressed,
    super.key,
  });

  /// The card, in design px; the native window is sized from these (keep
  /// in step with OverlayController.kt).
  static const double cardWidth = 420;
  static const double cardHeight = 136;
  static const double shadowRoom = 44;

  final BreakSession session;
  final Settings settings;
  final DateTime now;
  final bool closing;
  final ValueChanged<OverlayButton> onPressed;

  @override
  State<BreakStrip> createState() => _BreakStripState();
}

class _BreakStripState extends State<BreakStrip> {
  DynamicNotificationsController? _host;
  bool _shown = false;

  @override
  void didUpdateWidget(BreakStrip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.closing && !oldWidget.closing) _host?.dismiss();
  }

  void _show() {
    if (_shown || widget.closing) return;
    _shown = true;
    _host?.trigger(
      DynamicNotification(
        title: 'Break reminder',
        duration: null,
        dismissible: false,
        height: BreakStrip.cardHeight,
        builder: (context, _) => _ReminderBody(
          session: widget.session,
          settings: widget.settings,
          now: widget.now,
          closing: widget.closing,
          onPressed: widget.onPressed,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final background = parseHex(widget.settings.backgroundColor)!;
    return LayoutBuilder(
      builder: (context, c) {
        // The window starts at the top of the screen: the card sits at its
        // foot, above the room for the shadow.
        final top = math.max(
          0.0,
          c.maxHeight - BreakStrip.cardHeight - BreakStrip.shadowRoom,
        );
        return MediaQuery.removePadding(
          context: context,
          removeTop: true,
          child: DynamicNotifications(
            cardColor: background,
            shadowColor: const Color(0x4D000000),
            cardWidth: math.min(c.maxWidth - 32, BreakStrip.cardWidth),
            cardHeight: BreakStrip.cardHeight,
            cardRadius: BlinkRadii.card,
            gap: top,
            duration: null,
            child: Builder(
              builder: (context) {
                _host = DynamicNotifications.of(context);
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted) _show();
                });
                return const SizedBox.expand();
              },
            ),
          ),
        );
      },
    );
  }
}

class _ReminderBody extends StatelessWidget {
  const _ReminderBody({
    required this.session,
    required this.settings,
    required this.now,
    required this.closing,
    required this.onPressed,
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
                    fontWeight: FontWeight.w600,
                    color: main ? background : foreground,
                  ),
                ),
              ),
            ),
          ),
        );

    return DecoratedBox(
      decoration: ShapeDecoration(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(BlinkRadii.card),
          side: BorderSide(
            color: foreground.withValues(alpha: .12),
            width: context.hairline,
          ),
        ),
      ),
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    ClipOval(
                      child: SizedBox.square(
                        dimension: 46,
                        child: ColoredBox(
                          color: foreground.withValues(alpha: .08),
                          child: const BlinkMascot(
                            pose: MascotPose.awake,
                            size: 46,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            countdown
                                ? 'Break in $secondsLeft s'
                                : 'Break when you’re ready',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -.3,
                              color: foreground,
                            ),
                          ),
                          const SizedBox(height: 1),
                          Text(
                            sinceLastBreak(session.timeSinceLastBreakSeconds),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: foreground.withValues(alpha: .6),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const Spacer(),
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
            left: 28,
            right: 28,
            bottom: 5,
            height: 3,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: ColoredBox(
                color: foreground.withValues(alpha: .08),
                child: FractionallySizedBox(
                  alignment: AlignmentDirectional.centerStart,
                  widthFactor: fill,
                  child: ColoredBox(color: highlight),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
