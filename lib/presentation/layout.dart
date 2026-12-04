import 'package:material_ui/material_ui.dart';

/// The width of the v2-final phone frame. Every size in the design (and so
/// every size in this app) is in these design pixels.
const double designWidth = 320;

/// Largest scale: on a tablet the layout widens (responsive) rather than
/// growing without bound.
const double maxDesignScale = 1.4;

/// How many density-independent pixels one design pixel takes on a
/// screen whose shortest side is [shortestSide] dp. Phones fill their width
/// exactly as the 320 px mockup fills its frame; landscape uses the same
/// scale as portrait so nothing changes size when the phone turns.
double designScaleFor(double shortestSide) =>
    (shortestSide / designWidth).clamp(1.0, maxDesignScale);

/// Draws [child] in design pixels (dynamic): the child sees a screen of
/// `size / scale` and is painted `scale` times larger, so proportions match
/// v2-final on any phone. Insets, padding and keyboard are converted too;
/// touches map through the transform.
class DesignScale extends StatelessWidget {
  const DesignScale({super.key, required this.child, this.fromDisplay = false});

  final Widget child;

  /// Take the scale from the whole screen, not this window: the overlay's
  /// strip and card are small windows drawn at the app's scale (the
  /// native side sizes them in design pixels times the same factor).
  final bool fromDisplay;

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    var side = mq.size.shortestSide;
    if (fromDisplay) {
      final display = View.of(context).display;
      side = display.size.shortestSide / display.devicePixelRatio;
    }
    final s = designScaleFor(side);
    if (s == 1.0) return child;
    final size = mq.size / s;
    return MediaQuery(
      data: mq.copyWith(
        size: size,
        devicePixelRatio: mq.devicePixelRatio * s,
        padding: mq.padding / s,
        viewPadding: mq.viewPadding / s,
        viewInsets: mq.viewInsets / s,
        systemGestureInsets: mq.systemGestureInsets / s,
      ),
      child: Transform.scale(
        scale: s,
        alignment: Alignment.topLeft,
        child: OverflowBox(
          alignment: Alignment.topLeft,
          minWidth: size.width,
          maxWidth: size.width,
          minHeight: size.height,
          maxHeight: size.height,
          child: child,
        ),
      ),
    );
  }
}

/// The three layout classes (responsive). Widths are in design pixels.
enum LayoutClass {
  /// A phone held upright.
  compact,

  /// A phone on its side, or any short and wide window: side rail, two
  /// panes, nothing taller than the screen.
  landscape,

  /// A tablet or unfolded phone: wider than a phone in both directions.
  expanded,
}

extension LayoutClassContext on BuildContext {
  LayoutClass get layoutClass {
    final size = MediaQuery.sizeOf(this);
    if (size.width >= 560 && size.height < 520) return LayoutClass.landscape;
    if (size.width >= 560) return LayoutClass.expanded;
    return LayoutClass.compact;
  }

  bool get isWide => layoutClass != LayoutClass.compact;
}

/// Content width cap for single-column pages on wide screens.
const double readableWidth = 440;
