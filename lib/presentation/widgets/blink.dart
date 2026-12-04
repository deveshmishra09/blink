/// Blink's component set, drawn to `docs/ui-overhaul/v2/v2-final.html`.
///
/// Everything reads [BlinkTokens]; nothing here knows about settings or the
/// engine. Shape lock: controls are pills or circles, cards 28, inner cards
/// 20, sheets 32. Presses scale to 0.97 in 120 ms (no splash).
library;

import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../vendor/portal_labs/discrete_tabs/discrete_tabs.dart';
import '../theme.dart';

const _press = Duration(milliseconds: 120);
const _state = Duration(milliseconds: 160);

/// Scales its child to 0.97 while pressed; the whole child is the target.
class BlinkPressable extends StatefulWidget {
  const BlinkPressable({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.semanticLabel,
    this.button = true,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final String? semanticLabel;
  final bool button;

  @override
  State<BlinkPressable> createState() => _BlinkPressableState();
}

class _BlinkPressableState extends State<BlinkPressable> {
  bool _down = false;

  void _set(bool v) {
    if (_down != v) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null || widget.onLongPress != null;
    return Semantics(
      container: true,
      button: widget.button && enabled,
      enabled: enabled,
      label: widget.semanticLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: enabled ? (_) => _set(true) : null,
        onTapUp: enabled ? (_) => _set(false) : null,
        onTapCancel: () => _set(false),
        onTap: widget.onTap,
        onLongPress: widget.onLongPress,
        child: AnimatedScale(
          scale: _down ? .97 : 1,
          duration: _press,
          curve: Curves.easeOut,
          child: widget.semanticLabel == null
              ? widget.child
              : ExcludeSemantics(child: widget.child),
        ),
      ),
    );
  }
}

/// The reference toggle (`.tg`): a 52 x 30 pill with an inset hairline and
/// a 24 px knob that slides 22 px.
class BlinkToggle extends StatelessWidget {
  const BlinkToggle({
    super.key,
    required this.value,
    required this.onChanged,
    this.onHighlight = false,
    this.semanticLabel,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;

  /// Drawn on a highlighted card: lighter track, near-black knob.
  final bool onHighlight;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final track = value
        ? (onHighlight ? Colors.white.withValues(alpha: .6) : t.raised)
        : t.sunk;
    final knob = value
        ? (onHighlight ? const Color(0xFF111111) : t.solid)
        : (dark ? t.text1.withValues(alpha: .5) : t.raised);
    return Semantics(
      container: true,
      toggled: value,
      enabled: onChanged != null,
      label: semanticLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onChanged == null
            ? null
            : () {
                HapticFeedback.selectionClick();
                onChanged!(!value);
              },
        child: Opacity(
          opacity: onChanged == null ? .45 : 1,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOut,
            width: 52,
            height: 30,
            decoration: BoxDecoration(
              color: track,
              borderRadius: BorderRadius.circular(999),
            ),
            foregroundDecoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: t.line),
            ),
            child: AnimatedAlign(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOut,
              alignment: value ? Alignment.centerRight : Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.all(3),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: knob,
                    shape: BoxShape.circle,
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x33000000),
                        blurRadius: 2,
                        offset: Offset(0, 1),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

enum BlinkCircleStyle { raised, solid, ghost, highlight }

/// A round icon button (`.cbtn`): 44 px, a 20 px icon.
class BlinkCircleButton extends StatelessWidget {
  const BlinkCircleButton({
    super.key,
    required this.icon,
    required this.label,
    this.onPressed,
    this.style = BlinkCircleStyle.raised,
    this.size = 44,
    this.iconSize = 20,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final BlinkCircleStyle style;
  final double size;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final (bg, fg) = switch (style) {
      BlinkCircleStyle.raised => (t.raised, t.text1),
      BlinkCircleStyle.solid => (t.solid, t.onSolid),
      BlinkCircleStyle.ghost => (Colors.transparent, t.text1),
      BlinkCircleStyle.highlight => (t.highlight, t.onHighlight),
    };
    return Tooltip(
      message: label,
      excludeFromSemantics: true,
      child: BlinkPressable(
        onTap: onPressed,
        semanticLabel: label,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: bg,
            shape: BoxShape.circle,
            border: style == BlinkCircleStyle.ghost
                ? Border.all(color: t.lineStrong)
                : null,
          ),
          child: Icon(
            icon,
            size: iconSize,
            color: onPressed == null ? fg.withValues(alpha: .4) : fg,
          ),
        ),
      ),
    );
  }
}

/// A surface card: tile colour, 28 radius, optionally the highlight.
class BlinkCard extends StatelessWidget {
  const BlinkCard({
    super.key,
    required this.child,
    this.highlighted = false,
    this.padding = const EdgeInsets.all(14),
    this.radius = BlinkTokens.radiusCard,
    this.onTap,
    this.color,
  });

  final Widget child;
  final bool highlighted;
  final EdgeInsetsGeometry padding;
  final double radius;
  final VoidCallback? onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final card = AnimatedContainer(
      duration: _state,
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? (highlighted ? t.highlight : t.tile),
        borderRadius: BorderRadius.circular(radius),
      ),
      child: highlighted
          ? DefaultTextStyle.merge(
              style: TextStyle(color: t.onHighlight),
              child: IconTheme.merge(
                data: IconThemeData(color: t.onHighlight),
                child: child,
              ),
            )
          : child,
    );
    return onTap == null ? card : BlinkPressable(onTap: onTap, child: card);
  }
}

/// A bento card: icon circle top left, a control top right, title and
/// sub-line at the bottom. The highlighted card is the one that is "on".
class BlinkBentoCard extends StatelessWidget {
  const BlinkBentoCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.trailing,
    this.highlighted = false,
    this.onTap,
    this.height = 118,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? trailing;
  final bool highlighted;
  final VoidCallback? onTap;
  final double height;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return BlinkCard(
      highlighted: highlighted,
      onTap: onTap,
      padding: const EdgeInsets.all(12),
      child: SizedBox(
        height: height - 24,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: highlighted
                        ? Colors.white.withValues(alpha: .55)
                        : t.raised,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    icon,
                    size: 20,
                    color: highlighted ? t.onHighlight : t.text1,
                  ),
                ),
                // Shrinks only when the card is too narrow for it.
                Expanded(
                  child: Align(
                    alignment: Alignment.topRight,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.topRight,
                      child: trailing ?? const SizedBox.shrink(),
                    ),
                  ),
                ),
              ],
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: BlinkType.label.copyWith(
                    color: highlighted ? t.onHighlight : t.text1,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  subtitle,
                  style: BlinkType.caption.copyWith(
                    color: highlighted
                        ? Colors.black.withValues(alpha: .62)
                        : t.text2,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// The solid action (`.cta`): 60 px pill, label left, a 46 px highlight
/// knob right.
class BlinkActionPill extends StatelessWidget {
  const BlinkActionPill({
    super.key,
    required this.label,
    required this.icon,
    this.onPressed,
    this.quiet = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onPressed;

  /// The quiet form: tile colour, raised knob (a secondary action).
  final bool quiet;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final bg = quiet ? t.tile : t.solid;
    final fg = quiet ? t.text1 : t.onSolid;
    return BlinkPressable(
      onTap: onPressed,
      semanticLabel: label,
      child: Opacity(
        opacity: onPressed == null ? .45 : 1,
        child: Container(
          height: 60,
          padding: const EdgeInsets.fromLTRB(24, 0, 8, 0),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: BlinkType.action.copyWith(color: fg),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 10),
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: quiet ? t.raised : t.highlight,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  size: 20,
                  color: quiet ? t.text1 : t.onHighlight,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A segmented pill (`.seg`): 4 px inset, 38 px segments; the selected
/// one is raised.
class BlinkSegmented<T> extends StatelessWidget {
  const BlinkSegmented({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
  });

  final List<(T, String)> options;
  final T value;
  final ValueChanged<T>? onChanged;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: t.sunk,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        children: [
          for (final (v, label) in options)
            Expanded(
              child: Semantics(
                container: true,
                selected: v == value,
                button: true,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onChanged == null ? null : () => onChanged!(v),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    curve: Curves.easeOut,
                    height: 38,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: v == value ? t.raised : Colors.transparent,
                      borderRadius: BorderRadius.circular(999),
                      boxShadow: v == value
                          ? const [
                              BoxShadow(
                                color: Color(0x1F000000),
                                blurRadius: 3,
                                offset: Offset(0, 1),
                              ),
                            ]
                          : null,
                    ),
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: v == value
                            ? FontWeight.w500
                            : FontWeight.w400,
                        color: v == value ? t.text1 : t.text2,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// A setpoint card (`.value-card`): label, a 30 px value with its unit,
/// then − and + circles, 10 px apart.
class BlinkValueCard extends StatelessWidget {
  const BlinkValueCard({
    super.key,
    required this.label,
    required this.value,
    required this.unit,
    this.onMinus,
    this.onPlus,
    this.onTapValue,
    this.enabled = true,
  });

  final String label;
  final String value;
  final String unit;
  final VoidCallback? onMinus;
  final VoidCallback? onPlus;
  final VoidCallback? onTapValue;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Opacity(
      opacity: enabled ? 1 : .45,
      child: BlinkCard(
        child: Row(
          children: [
            Expanded(
              child: BlinkPressable(
                onTap: enabled ? onTapValue : null,
                semanticLabel: '$label $value $unit',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: BlinkType.caption.copyWith(
                        fontSize: 12.5,
                        color: t.text2,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text.rich(
                      TextSpan(
                        text: value,
                        style: BlinkType.value.copyWith(
                          fontSize: 30,
                          letterSpacing: -1.05,
                          height: 1.1,
                          color: t.text1,
                        ),
                        children: [
                          TextSpan(
                            text: ' $unit',
                            style: BlinkType.body.copyWith(
                              fontSize: 15,
                              color: t.text2,
                              letterSpacing: 0,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 10),
            BlinkCircleButton(
              icon: Icons.remove,
              label: 'Decrease $label',
              onPressed: enabled ? onMinus : null,
            ),
            const SizedBox(width: 10),
            BlinkCircleButton(
              icon: Icons.add,
              label: 'Increase $label',
              onPressed: enabled ? onPlus : null,
            ),
          ],
        ),
      ),
    );
  }
}

/// One tab of [BlinkTabBar].
typedef BlinkTab = ({IconData icon, String label});

/// The floating tab bar (`.tabbar`): 60 px, 6 px inset, the selected tab
/// a solid pill. The tabs are portal_labs' Discrete Tabs: the selected one
/// bounces open to show its label. [vertical] stands the bar on its side
/// as an icon-only rail for landscape (adaptive).
class BlinkTabBar extends StatelessWidget {
  const BlinkTabBar({
    super.key,
    required this.tabs,
    required this.index,
    required this.onSelect,
    this.vertical = false,
  });

  final List<BlinkTab> tabs;
  final int index;
  final ValueChanged<int> onSelect;
  final bool vertical;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Container(
      height: vertical ? null : 60,
      width: vertical ? 60 : null,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: Theme.of(context).brightness == Brightness.dark
            ? const Color(0xFF242424)
            : Colors.white,
        borderRadius: BorderRadius.circular(999),
        boxShadow: t.floatShadow,
      ),
      child: DiscreteTabs(
        tabs: [
          for (final tab in tabs)
            DiscreteTab(
              label: tab.label,
              icon: tab.icon,
              activeColor: t.onSolid,
            ),
        ],
        currentIndex: index,
        onSelect: onSelect,
        fill: true,
        spacing: 4,
        axis: vertical ? Axis.vertical : Axis.horizontal,
        style: DiscreteTabsStyle(
          backgroundColor: Colors.transparent,
          activeBackgroundColor: t.solid,
          inactiveIconColor: t.text2,
          extent: 48,
          iconSize: 21,
          padding: 14,
          labelStyle: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w500,
            letterSpacing: -0.1,
          ),
        ),
      ),
    );
  }
}

/// A grouped list on a tile surface; rows are split by hairlines.
class BlinkList extends StatelessWidget {
  const BlinkList({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return ClipRRect(
      borderRadius: BorderRadius.circular(BlinkTokens.radiusCard),
      child: ColoredBox(
        color: t.tile,
        child: Column(
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0) Divider(height: 1, thickness: 1, color: t.line),
              children[i],
            ],
          ],
        ),
      ),
    );
  }
}

/// A list row (`.li`): 12 / 14 padding, at least 58 px, a 38 px icon well,
/// a 14.5 px title over a 12 px sub-line, a trailing control (an 18 px
/// chevron when tappable and nothing else is given).
class BlinkListRow extends StatelessWidget {
  const BlinkListRow({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
    this.trailing,
    this.onTap,
    this.enabled = true,
  });

  final String title;
  final String? subtitle;
  final IconData? icon;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final row = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 58),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            if (icon != null) ...[
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: t.raised,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 19, color: t.text1),
              ),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: BlinkType.body.copyWith(
                      fontSize: 14.5,
                      height: 1.3,
                      color: t.text1,
                    ),
                  ),
                  if (subtitle != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 1),
                      child: Text(
                        subtitle!,
                        style: BlinkType.caption.copyWith(color: t.text2),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            trailing ??
                (onTap != null
                    ? Icon(Icons.chevron_right, size: 18, color: t.text3)
                    : const SizedBox.shrink()),
          ],
        ),
      ),
    );
    return Opacity(
      opacity: enabled ? 1 : .45,
      child: onTap == null || !enabled
          ? row
          : InkWell(onTap: onTap, highlightColor: t.sunk, child: row),
    );
  }
}

/// A small state tag; highlighted for a good state, sunk for one to act on.
class BlinkTag extends StatelessWidget {
  const BlinkTag(this.label, {super.key, this.highlighted = true});

  final String label;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: highlighted ? t.highlight : t.sunk,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: BlinkType.caption.copyWith(
          color: highlighted ? t.onHighlight : t.text2,
        ),
      ),
    );
  }
}

/// A slider in a 56 dp pill, with icons at both ends (lamp reference).
class BlinkSliderPill extends StatelessWidget {
  const BlinkSliderPill({
    super.key,
    required this.value,
    required this.onChanged,
    this.onChangeEnd,
    this.leading,
    this.trailing,
    this.min = 0,
    this.max = 1,
    this.semanticLabel,
  });

  final double value;
  final ValueChanged<double>? onChanged;
  final ValueChanged<double>? onChangeEnd;
  final Widget? leading;
  final Widget? trailing;
  final double min;
  final double max;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Container(
      height: 56,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: t.tile,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        children: [
          ?leading,
          const SizedBox(width: 10),
          Expanded(
            child: SliderTheme(
              data: SliderThemeData(
                trackHeight: 4,
                activeTrackColor: t.solid,
                inactiveTrackColor: t.lineStrong,
                thumbColor: t.raised,
                overlayShape: SliderComponentShape.noOverlay,
                thumbShape: _RingThumb(ring: t.solid, fill: t.raised),
                trackShape: const RoundedRectSliderTrackShape(),
              ),
              child: Slider(
                value: value.clamp(min, max),
                min: min,
                max: max,
                onChanged: onChanged,
                onChangeEnd: onChangeEnd,
                semanticFormatterCallback: semanticLabel == null
                    ? null
                    : (v) => '$semanticLabel ${(v * 100).round()}%',
              ),
            ),
          ),
          const SizedBox(width: 10),
          ?trailing,
        ],
      ),
    );
  }
}

class _RingThumb extends SliderComponentShape {
  const _RingThumb({required this.ring, required this.fill});

  final Color ring;
  final Color fill;

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) =>
      const Size.square(22);

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    required bool isDiscrete,
    required TextPainter labelPainter,
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required TextDirection textDirection,
    required double value,
    required double textScaleFactor,
    required Size sizeWithOverflow,
  }) {
    final canvas = context.canvas;
    canvas.drawCircle(
      center.translate(0, 1),
      11,
      Paint()
        ..color = const Color(0x40000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
    );
    canvas.drawCircle(center, 11, Paint()..color = ring);
    canvas.drawCircle(center, 5, Paint()..color = fill);
  }
}

/// Opens a Blink sheet (`.sheet`): page colour, 32 px top corners, the
/// 36 x 4 handle, a 22 px title and an optional 13 px line under it. On
/// wide screens it keeps a phone's width (responsive).
Future<T?> showBlinkSheet<T>(
  BuildContext context, {
  required String title,
  String? message,
  bool centerTitle = false,
  required WidgetBuilder builder,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    useRootNavigator: true,
    showDragHandle: false,
    constraints: const BoxConstraints(maxWidth: 420),
    builder: (context) {
      final t = context.tokens;
      return SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            16,
            10,
            16,
            30 + MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  margin: const EdgeInsets.fromLTRB(0, 4, 0, 16),
                  decoration: BoxDecoration(
                    color: t.text3.withValues(alpha: t.text3.a * .6),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 0, 4, 4),
                child: Text(
                  title,
                  textAlign: centerTitle ? TextAlign.center : TextAlign.start,
                  style: BlinkType.heading.copyWith(color: t.text1),
                ),
              ),
              if (message != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 0, 4, 10),
                  child: Text(
                    message,
                    style: BlinkType.body.copyWith(
                      fontSize: 13,
                      height: 1.45,
                      color: t.text2,
                    ),
                  ),
                ),
              const SizedBox(height: 4),
              builder(context),
            ],
          ),
        ),
      );
    },
  );
}

/// A value tile for sheets: a big light value over a small unit line.
class BlinkOptionTile extends StatelessWidget {
  const BlinkOptionTile({
    super.key,
    required this.value,
    required this.unit,
    required this.onTap,
    this.selected = false,
  });

  final String value;
  final String unit;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return BlinkPressable(
      onTap: onTap,
      semanticLabel: '$value $unit',
      child: Container(
        height: 74,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: t.tile,
          borderRadius: BorderRadius.circular(BlinkTokens.radiusInner),
          border: selected ? Border.all(color: t.text1, width: 2) : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                value,
                maxLines: 1,
                style: BlinkType.value.copyWith(
                  color: t.text1,
                  fontSize: value.length > 3 ? 18 : 22,
                ),
              ),
            ),
            Text(unit, style: BlinkType.caption.copyWith(color: t.text2)),
          ],
        ),
      ),
    );
  }
}

/// How [BlinkArc] lights its ticks.
enum ArcMode {
  /// Lit ticks and knob in the highlight: Blink is counting.
  counting,

  /// Lit ticks in grey: counting something that is not a break.
  muted,

  /// No lit ticks: nothing is counting.
  resting,
}

/// The Home dial: 55 ticks over 270 degrees. The first [fraction] of the
/// ticks are lit and a knob marks the end of the lit run; [value] and
/// [caption] sit in the middle.
class BlinkArc extends StatelessWidget {
  const BlinkArc({
    super.key,
    required this.fraction,
    required this.value,
    required this.caption,
    this.mode = ArcMode.counting,
    this.size = 176,
  });

  final double fraction;
  final String value;
  final String caption;
  final ArcMode mode;
  final double size;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final scale = size / 176;
    return Semantics(
      container: true,
      label: '$value $caption',
      excludeSemantics: true,
      child: SizedBox(
        width: size,
        height: size * 160 / 176,
        // The lit run and knob glide to a new value (250 ms ease-out).
        child: TweenAnimationBuilder<double>(
          tween: Tween(end: mode == ArcMode.resting ? 0 : fraction.clamp(0, 1)),
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 250),
          curve: Curves.easeOut,
          builder: (context, f, child) => CustomPaint(
            painter: _ArcPainter(
              fraction: f,
              lit: mode == ArcMode.muted ? t.text3 : t.highlight,
              knob: mode == ArcMode.muted ? t.text2 : t.highlight,
              tick: t.tick,
            ),
            child: child,
          ),
          child: Padding(
            padding: EdgeInsets.only(top: 52 * scale),
            child: Column(
              children: [
                FittedBox(
                  child: Text(
                    value,
                    style: BlinkType.display.copyWith(
                      color: t.text1,
                      fontSize: 33 * scale,
                      letterSpacing: -1.5 * scale,
                    ),
                  ),
                ),
                SizedBox(height: 4 * scale),
                Text(
                  caption,
                  style: BlinkType.caption.copyWith(
                    color: t.text2,
                    fontSize: 12.5 * 176 / 300 * scale,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ArcPainter extends CustomPainter {
  _ArcPainter({
    required this.fraction,
    required this.lit,
    required this.knob,
    required this.tick,
  });

  final double fraction;
  final Color lit;
  final Color knob;
  final Color tick;

  static const _n = 55;

  @override
  void paint(Canvas canvas, Size size) {
    // Drawn in the design's 300 x 272 box (viewBox 0 18 300 272).
    final s = size.width / 300;
    canvas.save();
    canvas.scale(s);
    canvas.translate(0, -18);
    const c = Offset(150, 150);
    Offset at(double r, double deg) {
      final a = (deg - 90) * math.pi / 180;
      return c + Offset(r * math.cos(a), r * math.sin(a));
    }

    final litCount = (fraction * _n).round();
    final paint = Paint()..strokeCap = StrokeCap.round;
    for (var i = 0; i < _n; i++) {
      final d = -135 + 270 * i / (_n - 1);
      final on = i < litCount;
      paint
        ..color = on ? lit : tick
        ..strokeWidth = on ? 3.4 : 2.2;
      canvas.drawLine(at(on ? 96 : 100, d), at(114, d), paint);
    }
    if (litCount > 0) {
      canvas.drawCircle(
        at(126, -135 + 270 * (litCount - 1) / (_n - 1)),
        7,
        Paint()..color = knob,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ArcPainter old) =>
      old.fraction != fraction ||
      old.lit != lit ||
      old.knob != knob ||
      old.tick != tick;
}

/// A solid pill with a centred label (Save, Apply).
class BlinkSolidButton extends StatelessWidget {
  const BlinkSolidButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.quiet = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool quiet;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return BlinkPressable(
      onTap: onPressed,
      semanticLabel: label,
      child: Opacity(
        opacity: onPressed == null ? .45 : 1,
        child: Container(
          height: 56,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          decoration: BoxDecoration(
            color: quiet ? t.tile : t.solid,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            label,
            style: BlinkType.action.copyWith(
              color: quiet ? t.text1 : t.onSolid,
            ),
          ),
        ),
      ),
    );
  }
}

/// A chip (`.chip`): 36 px pill, 14 px sides, solid when it is the main
/// choice.
class BlinkChip extends StatelessWidget {
  const BlinkChip({
    super.key,
    required this.label,
    required this.onTap,
    this.solid = false,
    this.icon,
  });

  final String label;
  final VoidCallback? onTap;
  final bool solid;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final fg = solid ? t.onSolid : t.text1;
    return BlinkPressable(
      onTap: onTap,
      semanticLabel: label,
      child: Opacity(
        opacity: onTap == null ? .45 : 1,
        child: Container(
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: solid ? t.solid : t.tile,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 16, color: fg),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: BlinkType.body.copyWith(fontSize: 13, color: fg),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One wheel of the time sheet: the current value big, neighbours ghosted,
/// a selection tick per item.
class BlinkWheel extends StatefulWidget {
  const BlinkWheel({
    super.key,
    required this.count,
    required this.label,
    required this.initial,
    required this.onChanged,
    this.fontSize = 72,
    this.semanticLabel,
  });

  final int count;
  final String Function(int index) label;
  final int initial;
  final ValueChanged<int> onChanged;
  final double fontSize;
  final String? semanticLabel;

  @override
  State<BlinkWheel> createState() => _BlinkWheelState();
}

class _BlinkWheelState extends State<BlinkWheel> {
  late final FixedExtentScrollController _c = FixedExtentScrollController(
    initialItem: widget.initial,
  );
  late int _index = widget.initial;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _step(int d) {
    final next = (_index + d).clamp(0, widget.count - 1);
    _c.animateToItem(
      next,
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final extent = widget.fontSize * 1.15;
    return Semantics(
      container: true,
      label: widget.semanticLabel,
      value: widget.label(_index),
      increasedValue: _index < widget.count - 1
          ? widget.label(_index + 1)
          : null,
      decreasedValue: _index > 0 ? widget.label(_index - 1) : null,
      onIncrease: () => _step(1),
      onDecrease: () => _step(-1),
      child: ExcludeSemantics(
        child: SizedBox(
          height: extent * 2.6,
          child: ListWheelScrollView.useDelegate(
            controller: _c,
            itemExtent: extent,
            diameterRatio: 3,
            physics: const FixedExtentScrollPhysics(),
            onSelectedItemChanged: (i) {
              HapticFeedback.selectionClick();
              setState(() => _index = i);
              widget.onChanged(i);
            },
            childDelegate: ListWheelChildBuilderDelegate(
              childCount: widget.count,
              builder: (context, i) {
                final cur = i == _index;
                return Center(
                  child: AnimatedDefaultTextStyle(
                    duration: const Duration(milliseconds: 120),
                    style: BlinkType.value.copyWith(
                      fontFamily: 'Geist',
                      fontSize: cur ? widget.fontSize : widget.fontSize * .53,
                      letterSpacing: cur ? -widget.fontSize * .05 : -1,
                      color: cur ? t.text1 : t.text3.withValues(alpha: .3),
                    ),
                    child: Text(widget.label(i)),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// A time of day sheet, in 5 minute steps (plus the current value and
/// 23:59). Returns minutes after midnight.
Future<int?> showTimeWheel(
  BuildContext context, {
  required String title,
  required int minutes,
}) {
  final values = <int>{
    for (var m = 0; m < 1440; m += 5) m,
    minutes,
    1439,
  }.toList()..sort();
  var picked = minutes;
  String label(int i) {
    final m = values[i];
    return '${(m ~/ 60).toString().padLeft(2, '0')}:'
        '${(m % 60).toString().padLeft(2, '0')}';
  }

  return showBlinkSheet<int>(
    context,
    title: title,
    centerTitle: true,
    builder: (context) => Column(
      children: [
        BlinkWheel(
          count: values.length,
          initial: values.indexOf(minutes),
          label: label,
          semanticLabel: title,
          onChanged: (i) => picked = values[i],
        ),
        const SizedBox(height: 14),
        BlinkSolidButton(
          label: 'Save',
          onPressed: () => Navigator.of(context).pop(picked),
        ),
      ],
    ),
  );
}

/// A duration sheet: hours, minutes and seconds wheels. Returns seconds.
Future<int?> showDurationWheel(
  BuildContext context, {
  required String title,
  required int seconds,
  int min = 1,
}) {
  final parts = [seconds ~/ 3600, seconds % 3600 ~/ 60, seconds % 60];
  return showBlinkSheet<int>(
    context,
    title: title,
    centerTitle: true,
    builder: (context) {
      final t = context.tokens;
      Widget wheel(int i, int count, String unit) => Expanded(
        child: Column(
          children: [
            BlinkWheel(
              count: count,
              initial: parts[i],
              fontSize: 44,
              semanticLabel: unit,
              label: (v) => v.toString().padLeft(2, '0'),
              onChanged: (v) => parts[i] = v,
            ),
            Text(unit, style: BlinkType.caption.copyWith(color: t.text2)),
          ],
        ),
      );
      return Column(
        children: [
          Row(
            children: [
              wheel(0, 24, 'hours'),
              wheel(1, 60, 'minutes'),
              wheel(2, 60, 'seconds'),
            ],
          ),
          const SizedBox(height: 14),
          BlinkSolidButton(
            label: 'Save',
            onPressed: () {
              final s = parts[0] * 3600 + parts[1] * 60 + parts[2];
              Navigator.of(context).pop(s < min ? min : s);
            },
          ),
        ],
      );
    },
  );
}
