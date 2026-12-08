import 'package:material_ui/material_ui.dart';

import '../../vendor/dynamic_notifications/dynamic_notifications.dart';
import '../theme.dart';
import 'mascot.dart';

/// Blink's toasts: one card pulled out of the top edge like liquid
/// (dynamic notifications), raised from anywhere under [BlinkToastHost]
/// with [BlinkToast.success], [BlinkToast.warning] or [BlinkToast.error].
/// One shows at a time; a new one replaces it. Success carries the mascot,
/// the others an icon; only the outcome's colour changes.
abstract final class BlinkToast {
  static const Color warn = Color(0xFFE8A33D);
  static const Color danger = Color(0xFFE5484D);

  static void success(BuildContext context, String title, String message) =>
      _show(context, _Kind.success, title, message);

  static void warning(BuildContext context, String title, String message) =>
      _show(context, _Kind.warning, title, message);

  static void error(BuildContext context, String title, String message) =>
      _show(context, _Kind.error, title, message);

  /// Context, not a problem: why a control is locked, what unlocks it.
  static void info(BuildContext context, String title, String message) =>
      _show(context, _Kind.info, title, message);

  static void _show(
    BuildContext context,
    _Kind kind,
    String title,
    String message,
  ) {
    DynamicNotifications.maybeOf(context)?.trigger(
      DynamicNotification(
        title: title,
        message: message,
        builder: (context, n) =>
            _ToastBody(kind: kind, title: title, message: message),
      ),
    );
  }
}

enum _Kind { success, warning, error, info }

class _ToastBody extends StatelessWidget {
  const _ToastBody({
    required this.kind,
    required this.title,
    required this.message,
  });

  final _Kind kind;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final (accent, icon, symbol) = switch (kind) {
      _Kind.success => (t.text1, null, Icons.check_rounded),
      _Kind.warning => (
        BlinkToast.warn,
        Icons.warning_amber_rounded,
        Icons.priority_high_rounded,
      ),
      _Kind.error => (
        BlinkToast.danger,
        Icons.error_outline_rounded,
        Icons.close_rounded,
      ),
      _Kind.info => (t.text1, Icons.info_outline_rounded, Icons.lock_outline),
    };
    final symbolColor = kind == _Kind.success ? t.highlight : accent;
    return DefaultTextStyle(
      style: BlinkType.body.copyWith(fontFamily: 'Urbanist', color: t.text1),
      child: Padding(
        padding: const EdgeInsets.only(left: 13, right: 20),
        child: Row(
          children: [
            ClipOval(
              child: SizedBox.square(
                dimension: 46,
                child: ColoredBox(
                  color: t.muted,
                  child: icon == null
                      ? const BlinkMascot(pose: MascotPose.awake, size: 46)
                      : Icon(icon, size: 22, color: accent),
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
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: BlinkType.label.copyWith(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -.3,
                      color: accent,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    message,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: BlinkType.sub.copyWith(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: t.text2,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Icon(symbol, size: 24, color: symbolColor),
          ],
        ),
      ),
    );
  }
}

/// Holds the toasts above the app's pages and sheets.
abstract final class BlinkToastHost {
  /// [child] (the app's navigator) under the toast layer; for
  /// `MaterialApp.builder`.
  static Widget over(Widget child) => _Host(child: child);
}

class _Host extends StatelessWidget {
  const _Host({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return DynamicNotifications(
      cardColor: dark ? const Color(0xFF18181B) : t.navBg,
      shadowColor: dark ? const Color(0x66000000) : const Color(0x3310131C),
      child: child,
    );
  }
}

/// Why a control can't be used right now: while [why] is set, a tap
/// anywhere on [child] raises an info toast with the reason and what
/// unlocks it, instead of doing nothing. With [why] null, [child] as is.
class BlinkExplain extends StatelessWidget {
  const BlinkExplain({required this.why, required this.child, super.key});

  /// Title and message, both short (one line each in the toast).
  final (String, String)? why;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final why = this.why;
    if (why == null) return child;
    return Stack(
      children: [
        child,
        Positioned.fill(
          child: Semantics(
            button: true,
            hint: '${why.$1}. ${why.$2}',
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => BlinkToast.info(context, why.$1, why.$2),
            ),
          ),
        ),
      ],
    );
  }
}
