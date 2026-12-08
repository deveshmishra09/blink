/// Blink's component set, drawn to `docs/ui-overhaul/v5/v5-redesign.html`.
///
/// Everything reads [BlinkTokens]; nothing here knows about settings or the
/// engine. Shape rule: every rounded rectangle is a squircle from
/// [BlinkRadii], nested shapes concentric. Alignment rule: containers sit
/// on the screen's edge line, their content 14 px inside the inner surface
/// (21 from the container's outer edge). Presses scale to 0.97 in 120 ms.
library;

import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../vendor/portal_labs/discrete_tabs/discrete_tabs.dart';
import '../theme.dart';

const _press = Duration(milliseconds: 120);
const _state = Duration(milliseconds: 180);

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

/// The square switch (`.sq`): a 50 x 30 squircle, radius 10, with a 24 px
/// knob of radius 7, 3 px in. [small] is the 38 x 22 tile switch.
class BlinkToggle extends StatelessWidget {
  const BlinkToggle({
    super.key,
    required this.value,
    required this.onChanged,
    this.onHighlight = false,
    this.small = false,
    this.semanticLabel,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;

  /// Drawn on a highlighted tile: near-black track, near-white knob.
  final bool onHighlight;
  final bool small;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final w = small ? 38.0 : 50.0;
    final h = small ? 22.0 : 30.0;
    final inset = small ? 2.0 : 3.0;
    final knob = h - inset * 2;
    final track = value
        ? (onHighlight ? const Color(0xFF18181B) : t.solid)
        : t.muted;
    final knobColor = value
        ? (onHighlight ? const Color(0xFFFAFAFA) : t.onSolid)
        : t.text2;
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
            duration: _state,
            curve: Curves.easeOut,
            width: w,
            height: h,
            padding: EdgeInsets.all(inset),
            decoration: ShapeDecoration(
              color: track,
              shape: squircle(BlinkRadii.small),
            ),
            child: AnimatedAlign(
              duration: _state,
              curve: Curves.easeOut,
              alignment: value ? Alignment.centerRight : Alignment.centerLeft,
              child: AnimatedContainer(
                duration: _state,
                width: knob,
                height: knob,
                decoration: ShapeDecoration(
                  color: knobColor,
                  shape: squircle(BlinkRadii.knob),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

enum BlinkCircleStyle { plain, solid, highlight }

/// A round icon button (`.cb`): 40 px, a faint wash inside a 1 px border,
/// an 18 px icon. `size: 32` is the small one in rows.
class BlinkCircleButton extends StatelessWidget {
  const BlinkCircleButton({
    super.key,
    required this.icon,
    required this.label,
    this.onPressed,
    this.style = BlinkCircleStyle.plain,
    this.size = 40,
    this.iconSize,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final BlinkCircleStyle style;
  final double size;
  final double? iconSize;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final (bg, fg) = switch (style) {
      BlinkCircleStyle.plain => (t.wash, t.text1),
      BlinkCircleStyle.solid => (t.solid, t.onSolid),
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
            border: style == BlinkCircleStyle.plain
                ? Border.all(color: t.border, width: context.hairline)
                : null,
          ),
          child: Icon(
            icon,
            size: iconSize ?? (size < 36 ? 15 : 18),
            color: onPressed == null ? fg.withValues(alpha: .4) : fg,
          ),
        ),
      ),
    );
  }
}

/// The dual-edge card (`.bz`): a 6 px outer ring (a faint wash inside a
/// 1 px border, radius 30) holding the inner surface (radius 24, card
/// colour, a 1 px light along its top). [padding] is inside the inner
/// surface; 14 px sides put content on the shared content line.
class BlinkCard extends StatelessWidget {
  const BlinkCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
    this.highlighted = false,
    this.innerColor,
    this.innerGradient,
    this.onTap,
    this.height,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  /// The "on" tile: the inner surface in the highlight colour.
  final bool highlighted;

  /// The inner surface in another colour (the break preview, the night
  /// stage of the mascot).
  final Color? innerColor;

  /// A gradient for the inner surface (the mascot's night stage).
  final Gradient? innerGradient;
  final VoidCallback? onTap;

  /// Height of the whole card, when fixed.
  final double? height;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final inner = innerColor ?? (highlighted ? t.highlight : t.card);
    final plain = innerColor == null && innerGradient == null && !highlighted;
    Widget content = child;
    if (highlighted) {
      content = DefaultTextStyle.merge(
        style: TextStyle(color: t.onHighlight),
        child: IconTheme.merge(
          data: IconThemeData(color: t.onHighlight),
          child: child,
        ),
      );
    }
    // The ring and its border are drawn at real dp (6 and 1), not design
    // pixels, so the dual edge stays fine on large phones; what the ring
    // gives back goes into the padding, keeping content on its line.
    final hair = context.hairline;
    final ring = BlinkSpace.ring * hair;
    final innerRadius = BlinkRadii.card - ring - hair;
    final card = Container(
      height: height,
      padding: EdgeInsets.all(ring),
      decoration: ShapeDecoration(
        color: t.wash,
        shape: squircle(
          BlinkRadii.card,
          side: BorderSide(color: t.border, width: hair),
        ),
      ),
      child: AnimatedContainer(
        duration: _state,
        decoration: ShapeDecoration(
          color: innerGradient == null ? inner : null,
          gradient: innerGradient,
          shape: squircle(innerRadius),
          shadows: plain
              ? [
                  BoxShadow(
                    color: t.innerHighlight,
                    offset: const Offset(0, 1),
                    blurStyle: BlurStyle.inner,
                  ),
                ]
              : null,
        ),
        // The clip follows the inner surface; the padding sits inside it,
        // so only overflowing content is cut, never the content's corners.
        child: ClipRSuperellipse(
          borderRadius: BorderRadius.circular(innerRadius),
          child: Padding(
            padding: padding.add(
              EdgeInsets.all(BlinkSpace.ring + 1 - ring - hair),
            ),
            child: content,
          ),
        ),
      ),
    );
    return onTap == null ? card : BlinkPressable(onTap: onTap, child: card);
  }
}

/// Rows in one card, split by hairlines on the content line.
class BlinkList extends StatelessWidget {
  const BlinkList({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return BlinkCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) Divider(height: 1, thickness: 1, color: t.divider),
            children[i],
          ],
        ],
      ),
    );
  }
}

/// A list row (`.row`): a plain 20 px icon, a 14 px semibold title over an
/// 11.5 px sub-line, a trailing control (a 20 px chevron when tappable and
/// nothing else is given). 14 px above and below; sits on the content
/// line of its card.
class BlinkListRow extends StatelessWidget {
  const BlinkListRow({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
    this.leading,
    this.trailing,
    this.onTap,
    this.enabled = true,
    this.vertical = 14,
  });

  final String title;
  final String? subtitle;
  final IconData? icon;

  /// A leading widget in place of [icon] (a play glyph, a colour).
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool enabled;
  final double vertical;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final lead =
        leading ?? (icon == null ? null : Icon(icon, size: 20, color: t.text1));
    final tail =
        trailing ??
        (onTap != null
            ? Icon(Icons.chevron_right, size: 20, color: t.text2)
            : const SizedBox.shrink());
    final row = Padding(
      padding: EdgeInsets.symmetric(vertical: vertical),
      child: LayoutBuilder(
        builder: (context, c) => Row(
          children: [
            if (lead != null) ...[
              SizedBox(width: 22, height: 22, child: Center(child: lead)),
              const SizedBox(width: 14),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: BlinkType.label.copyWith(color: t.text1),
                  ),
                  if (subtitle != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        subtitle!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: BlinkType.sub.copyWith(color: t.text2),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 14),
            // The title keeps at least 64 px; a wide control (large text)
            // scales down rather than overflow.
            ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: math.max(
                  0,
                  c.maxWidth - 64 - 14 - (lead != null ? 36 : 0),
                ),
              ),
              child: FittedBox(fit: BoxFit.scaleDown, child: tail),
            ),
          ],
        ),
      ),
    );
    return Opacity(
      opacity: enabled ? 1 : .45,
      child: onTap == null || !enabled
          ? Semantics(container: true, child: row)
          : Semantics(
              container: true,
              button: true,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onTap,
                child: row,
              ),
            ),
    );
  }
}

/// A Home tile (`.tile`): a dual-edge card with a plain icon top left, a
/// small switch top right, title and sub-line at the bottom. The tile that
/// is "on" fills with the highlight.
class BlinkBentoCard extends StatelessWidget {
  const BlinkBentoCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.trailing,
    this.highlighted = false,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? trailing;
  final bool highlighted;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final fg = highlighted ? t.onHighlight : t.text1;
    return BlinkCard(
      highlighted: highlighted,
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: SizedBox(
        height: 76,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, size: 20, color: fg),
                const Spacer(),
                ?trailing,
              ],
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: BlinkType.label.copyWith(color: fg),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: BlinkType.sub.copyWith(
                    color: highlighted
                        ? Colors.black.withValues(alpha: .6)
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

/// The main action (`.cta`): a 56 px pill, label 21 px in from the left
/// (on the content line), a 44 px highlight knob 6 px from the right.
/// Every call to action in Blink is this pill (Start break now, Save,
/// Apply, Done, Quit); [quiet] is the secondary one beside it.
/// Two answers in one container: the way back on the left (muted), the
/// main action on the right (solid, or red when it destroys something),
/// always the same size. Every Cancel/Confirm pair in the app uses it;
/// [message] puts a line of context above the buttons.
class BlinkConfirmBar extends StatelessWidget {
  const BlinkConfirmBar({
    super.key,
    required this.cancelLabel,
    required this.onCancel,
    required this.confirmLabel,
    required this.onConfirm,
    this.message,
    this.destructive = false,
  });

  final String cancelLabel;
  final VoidCallback? onCancel;
  final String confirmLabel;
  final VoidCallback? onConfirm;
  final String? message;
  final bool destructive;

  static const Color danger = Color(0xFFC93C40);

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    Widget button(String label, VoidCallback? onTap, Color bg, Color fg) =>
        BlinkPressable(
          onTap: onTap,
          semanticLabel: label,
          child: Container(
            height: 52,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(26),
            ),
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: BlinkType.action.copyWith(fontSize: 16, color: fg),
            ),
          ),
        );
    final cancel = button(cancelLabel, onCancel, t.muted, t.text1);
    final confirm = button(
      confirmLabel,
      onConfirm,
      destructive ? danger : t.solid,
      destructive ? const Color(0xFFFFFFFF) : t.onSolid,
    );
    final note = message == null
        ? null
        : Text(
            message!,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: BlinkType.sub.copyWith(color: t.text2),
          );
    return LayoutBuilder(
      builder: (context, c) {
        // Wide (landscape, tablets): one row, the note on the left and two
        // equal buttons on the right, so the bar stays one button tall.
        final wide = c.maxWidth >= 560;
        return Container(
          padding: EdgeInsets.fromLTRB(
            wide && note != null ? 20 : 6,
            message == null || wide ? 6 : 14,
            6,
            6,
          ),
          decoration: BoxDecoration(
            color: t.card,
            borderRadius: BorderRadius.circular(32),
            border: Border.all(color: t.border, width: context.hairline),
          ),
          child: wide
              ? Row(
                  children: [
                    if (note != null) ...[
                      Expanded(child: note),
                      const SizedBox(width: 12),
                      SizedBox(width: 150, child: cancel),
                      const SizedBox(width: 6),
                      SizedBox(width: 150, child: confirm),
                    ] else ...[
                      Expanded(child: cancel),
                      const SizedBox(width: 6),
                      Expanded(child: confirm),
                    ],
                  ],
                )
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (note != null)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
                        child: note,
                      ),
                    Row(
                      children: [
                        Expanded(child: cancel),
                        const SizedBox(width: 6),
                        Expanded(child: confirm),
                      ],
                    ),
                  ],
                ),
        );
      },
    );
  }
}

class BlinkActionPill extends StatelessWidget {
  const BlinkActionPill({
    super.key,
    required this.label,
    required this.icon,
    this.onPressed,
    this.quiet = false,
    this.blocked = false,
    this.neutral = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onPressed;

  /// The knob in the pill's own ink instead of the highlight (onboarding,
  /// before a highlight has been chosen).
  final bool neutral;

  /// Drawn as unavailable but still tappable, so a tap can say what is
  /// missing (the permissions step).
  final bool blocked;

  /// The quiet form: muted pill, a solid knob (a secondary action).
  final bool quiet;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final bg = quiet ? t.muted : t.solid;
    final fg = quiet ? t.text1 : t.onSolid;
    return BlinkPressable(
      onTap: onPressed,
      semanticLabel: blocked ? '$label, unavailable' : label,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 200),
        opacity: onPressed == null || blocked ? .45 : 1,
        child: Container(
          height: 56,
          padding: const EdgeInsets.fromLTRB(21, 0, 6, 0),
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
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: quiet
                      ? t.solid
                      : neutral
                      ? t.onSolid
                      : t.highlight,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  size: 20,
                  color: quiet
                      ? t.onSolid
                      : neutral
                      ? t.solid
                      : t.onHighlight,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A segmented control (`.seg`): radius 10, 3 px in, 28 px segments of
/// radius 7; the chosen one lifts in the card colour. Segments take their
/// label's width unless [expand].
class BlinkSegmented<T> extends StatelessWidget {
  const BlinkSegmented({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
    this.icons,
    this.expand = false,
  });

  final List<(T, String)> options;
  final T value;
  final ValueChanged<T>? onChanged;

  /// Icons in place of the labels (the labels stay for screen readers).
  final List<IconData>? icons;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    Widget segment(int i) {
      final (v, label) = options[i];
      final on = v == value;
      final fg = on ? t.text1 : t.text2;
      return Semantics(
        container: true,
        selected: on,
        button: true,
        label: label,
        onTap: onChanged == null ? null : () => onChanged!(v),
        excludeSemantics: icons != null,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onChanged == null ? null : () => onChanged!(v),
          child: AnimatedContainer(
            duration: _state,
            curve: Curves.easeOut,
            height: 28,
            padding: EdgeInsets.symmetric(horizontal: icons != null ? 10 : 12),
            alignment: Alignment.center,
            decoration: ShapeDecoration(
              color: on ? t.card : Colors.transparent,
              shape: squircle(BlinkRadii.knob),
              shadows: on
                  ? const [
                      BoxShadow(
                        color: Color(0x1F000000),
                        blurRadius: 3,
                        offset: Offset(0, 1),
                      ),
                    ]
                  : null,
            ),
            child: icons != null
                ? Icon(icons![i], size: 16, color: fg)
                : Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: on ? FontWeight.w600 : FontWeight.w400,
                      color: fg,
                    ),
                  ),
          ),
        ),
      );
    }

    return Opacity(
      opacity: onChanged == null ? .45 : 1,
      child: Container(
        padding: const EdgeInsets.all(3),
        decoration: ShapeDecoration(
          color: t.muted,
          shape: squircle(BlinkRadii.small),
        ),
        child: Row(
          mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
          children: [
            for (var i = 0; i < options.length; i++)
              expand ? Expanded(child: segment(i)) : segment(i),
          ],
        ),
      ),
    );
  }
}

/// A setpoint row: caption over a light value with its unit, then small
/// − and + circles.
class BlinkValueRow extends StatelessWidget {
  const BlinkValueRow({
    super.key,
    required this.label,
    required this.value,
    required this.unit,
    this.onMinus,
    this.onPlus,
    this.onTapValue,
    this.enabled = true,
    this.dense = false,
  });

  final String label;
  final String value;
  final String unit;
  final VoidCallback? onMinus;
  final VoidCallback? onPlus;
  final VoidCallback? onTapValue;
  final bool enabled;

  /// Less space above and below (a short landscape screen).
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Opacity(
      opacity: enabled ? 1 : .45,
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: dense ? 5 : 12),
        child: Row(
          children: [
            Expanded(
              child: BlinkPressable(
                onTap: enabled ? onTapValue : null,
                semanticLabel: '$label $value $unit',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: BlinkType.sub.copyWith(color: t.text2)),
                    const SizedBox(height: 1),
                    Text.rich(
                      TextSpan(
                        text: value,
                        style: BlinkType.value.copyWith(color: t.text1),
                        children: [
                          TextSpan(
                            text: ' $unit',
                            style: BlinkType.caption.copyWith(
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
            BlinkCircleButton(
              icon: Icons.remove,
              label: 'Decrease $label',
              size: 32,
              onPressed: enabled ? onMinus : null,
            ),
            const SizedBox(width: 8),
            BlinkCircleButton(
              icon: Icons.add,
              label: 'Increase $label',
              size: 32,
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

/// The tab bar (`.nav`): a capsule holding portal_labs' Discrete Tabs,
/// 5 px in, 46 px tabs, the selected one a solid pill that bounces open to
/// show its label. [vertical] stands it on its side as an icon-only rail
/// for landscape.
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
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: t.navBg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: t.border, width: context.hairline),
        boxShadow: t.navShadow,
      ),
      child: _sized(
        DiscreteTabs(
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
          fill: !vertical,
          spacing: 4,
          axis: vertical ? Axis.vertical : Axis.horizontal,
          style: DiscreteTabsStyle(
            backgroundColor: Colors.transparent,
            activeBackgroundColor: t.solid,
            inactiveIconColor: t.text2,
            extent: 46,
            iconSize: 21,
            padding: 14,
            labelStyle: const TextStyle(
              fontFamily: 'Urbanist',
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }

  /// The rail's tabs stand in a column of fixed height.
  Widget _sized(Widget tabs) => vertical
      ? SizedBox(
          width: 46,
          height: this.tabs.length * 46.0 + (this.tabs.length - 1) * 4,
          child: tabs,
        )
      // Three 46 px icons and a 124 px pill: wide enough for the longest
      // label, the same width whichever tab is open.
      : SizedBox(
          width: (this.tabs.length - 1) * 50.0 + 124,
          height: 46,
          child: tabs,
        );
}

/// A small state tag; highlighted for a good state, muted for one to act
/// on.
class BlinkTag extends StatelessWidget {
  const BlinkTag(this.label, {super.key, this.highlighted = true});

  final String label;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: highlighted ? t.highlight : t.muted,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: BlinkType.sub.copyWith(
          color: highlighted ? t.onHighlight : t.text2,
        ),
      ),
    );
  }
}

/// A round tick (`.ck`): an empty ring, or a solid disc with a check.
class BlinkCheck extends StatelessWidget {
  const BlinkCheck({super.key, required this.on});

  final bool on;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return AnimatedContainer(
      duration: _state,
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: on ? t.solid : Colors.transparent,
        border: Border.all(
          color: on ? t.solid : t.border,
          width: 1.5 * context.hairline,
        ),
      ),
      child: on ? Icon(Icons.check, size: 14, color: t.onSolid) : null,
    );
  }
}

/// A slider row (`.sl`): leading, a 4 px track with a ring thumb that
/// takes all the room left, trailing. Lives inside a card.
class BlinkSlider extends StatelessWidget {
  const BlinkSlider({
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
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          ?leading,
          if (leading != null) const SizedBox(width: 12),
          Expanded(
            child: SliderTheme(
              data: SliderThemeData(
                trackHeight: 4,
                activeTrackColor: t.solid,
                inactiveTrackColor: t.muted,
                thumbColor: t.card,
                overlayShape: SliderComponentShape.noOverlay,
                thumbShape: _RingThumb(ring: t.solid, fill: t.card),
                trackShape: const _FullWidthTrack(),
              ),
              child: SizedBox(
                height: 34,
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
          ),
          if (trailing != null) const SizedBox(width: 12),
          ?trailing,
        ],
      ),
    );
  }
}

/// A rounded track that runs the slider's full width.
class _FullWidthTrack extends RoundedRectSliderTrackShape {
  const _FullWidthTrack();

  @override
  Rect getPreferredRect({
    required RenderBox parentBox,
    Offset offset = Offset.zero,
    required SliderThemeData sliderTheme,
    bool isEnabled = false,
    bool isDiscrete = false,
  }) {
    final h = sliderTheme.trackHeight ?? 4;
    const pad = 10.0;
    return Rect.fromLTWH(
      offset.dx + pad,
      offset.dy + (parentBox.size.height - h) / 2,
      parentBox.size.width - pad * 2,
      h,
    );
  }
}

class _RingThumb extends SliderComponentShape {
  const _RingThumb({required this.ring, required this.fill});

  final Color ring;
  final Color fill;

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) =>
      const Size.square(20);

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
      10,
      Paint()
        ..color = const Color(0x40000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
    );
    canvas.drawCircle(center, 10, Paint()..color = ring);
    canvas.drawCircle(center, 5, Paint()..color = fill);
  }
}

/// A section label (`.eb`): 10 px, bold, wide-spaced capitals, on the
/// screen's edge line. 22 px above, 12 below; [first] is 12 above.
class BlinkSection extends StatelessWidget {
  const BlinkSection(this.label, {super.key, this.first = false});

  final String label;
  final bool first;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(0, first ? 12 : 22, 0, 12),
    child: Semantics(
      header: true,
      child: Text(
        label.toUpperCase(),
        style: BlinkType.eyebrow.copyWith(color: context.tokens.text3),
      ),
    ),
  );
}

/// The top bar (`.top`): a 40 px slot each side and a centred title.
class BlinkTopBar extends StatelessWidget {
  const BlinkTopBar({
    super.key,
    required this.title,
    this.leading,
    this.trailing,
    this.back = false,
  });

  final String title;
  final Widget? leading;
  final Widget? trailing;
  final bool back;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final lead = back
        ? BlinkCircleButton(
            icon: Icons.arrow_back,
            label: 'Back',
            onPressed: () => Navigator.of(context).maybePop(),
          )
        : leading;
    return SizedBox(
      height: 48,
      child: Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Row(
          children: [
            SizedBox(width: 40, child: lead),
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: BlinkType.barTitle.copyWith(color: t.text1),
                ),
              ),
            ),
            SizedBox(width: 40, child: trailing),
          ],
        ),
      ),
    );
  }
}

/// A From / Until box (`.tb`): a faint fill inside a 1 px border, radius
/// 14, a small label over a 19 px time.
class BlinkTimeBox extends StatelessWidget {
  const BlinkTimeBox({
    super.key,
    required this.label,
    required this.value,
    this.onTap,
  });

  final String label;
  final String value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return BlinkPressable(
      onTap: onTap,
      semanticLabel: '$label $value',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: ShapeDecoration(
          color: t.tileBg,
          shape: squircle(
            BlinkRadii.mid,
            side: BorderSide(color: t.border, width: context.hairline),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: BlinkType.caption.copyWith(fontSize: 11, color: t.text2),
            ),
            Text(
              value,
              style: BlinkType.value.copyWith(
                fontSize: 19,
                fontWeight: FontWeight.w400,
                color: t.text1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Opens a Blink sheet (`.sheet`): page colour, 30 px top corners, the
/// 36 x 4 handle, a 19 px title and an optional line under it, 16 px from
/// every edge. On wide screens it keeps a phone's width (responsive).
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
    constraints: const BoxConstraints(maxWidth: 440),
    builder: (context) {
      final t = context.tokens;
      return SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            16,
            8,
            16,
            16 + MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(
                    color: t.text3.withValues(alpha: .5),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              Text(
                title,
                textAlign: centerTitle ? TextAlign.center : TextAlign.start,
                style: BlinkType.heading.copyWith(color: t.text1),
              ),
              if (message != null)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    message,
                    textAlign: centerTitle ? TextAlign.center : TextAlign.start,
                    style: BlinkType.caption.copyWith(
                      fontSize: 12.5,
                      color: t.text2,
                    ),
                  ),
                ),
              const SizedBox(height: 12),
              builder(context),
            ],
          ),
        ),
      );
    },
  );
}

/// A value box for sheets (`.tb.opt`): a big light value over a small
/// unit line.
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
    final word = value.length > 3;
    return BlinkPressable(
      onTap: onTap,
      semanticLabel: '$value $unit',
      child: Container(
        height: 66,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: ShapeDecoration(
          color: t.tileBg,
          shape: squircle(
            BlinkRadii.mid,
            side: BorderSide(
              color: selected ? t.text1 : t.border,
              width: (selected ? 1.5 : 1) * context.hairline,
            ),
          ),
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
                style: word
                    ? BlinkType.label.copyWith(fontSize: 16, color: t.text1)
                    : BlinkType.value.copyWith(fontSize: 21, color: t.text1),
              ),
            ),
            Text(
              unit,
              style: BlinkType.caption.copyWith(fontSize: 11, color: t.text2),
            ),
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
/// [caption] sit in the middle, or [center] in their place.
class BlinkArc extends StatelessWidget {
  const BlinkArc({
    super.key,
    required this.fraction,
    required this.value,
    required this.caption,
    this.mode = ArcMode.counting,
    this.size = 176,
    this.center,
  });

  final double fraction;
  final String value;
  final String caption;
  final ArcMode mode;
  final double size;
  final Widget? center;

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
          child:
              center ??
              Padding(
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
                        fontSize: 7.4 * scale,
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

/// A pill button (`.pill`): 42 px, a 16 px icon and a 13 px semibold
/// label; solid for the main choice. Takes the row's width when placed in
/// an [Expanded].
class BlinkChip extends StatelessWidget {
  const BlinkChip({
    super.key,
    required this.label,
    required this.onTap,
    this.solid = false,
    this.done = false,
    this.icon,
  });

  final String label;
  final VoidCallback? onTap;
  final bool solid;

  /// A finished state (Allowed): the highlight colour, not dimmed, and
  /// the same size as the chip it replaces.
  final bool done;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final fg = done
        ? t.onHighlight
        : solid
        ? t.onSolid
        : t.text1;
    return BlinkPressable(
      onTap: onTap,
      semanticLabel: label,
      child: Opacity(
        opacity: onTap == null && !done ? .45 : 1,
        child: Container(
          height: 42,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: done
                ? t.highlight
                : solid
                ? t.solid
                : t.muted,
            borderRadius: BorderRadius.circular(999),
            // A muted chip next to a solid one reads smaller without an
            // edge; the hairline draws inside, so both stay one size.
            border: solid || done
                ? null
                : Border.all(color: t.border, width: context.hairline),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 16, color: fg),
                const SizedBox(width: 6),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: fg,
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

/// One wheel of the time sheet: the current value big, neighbours ghosted.
class BlinkWheel extends StatefulWidget {
  const BlinkWheel({
    super.key,
    required this.count,
    required this.label,
    required this.initial,
    required this.onChanged,
    this.fontSize = 64,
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
    final extent = widget.fontSize * 1.1;
    return Semantics(
      container: true,
      label: widget.semanticLabel,
      value: widget.label(_index),
      increasedValue: _index < widget.count - 1
          ? widget.label(_index + 1)
          : null,
      decreasedValue: _index > 0 ? widget.label(_index - 1) : null,
      onIncrease: _index < widget.count - 1 ? () => _step(1) : null,
      onDecrease: _index > 0 ? () => _step(-1) : null,
      child: ExcludeSemantics(
        child: SizedBox(
          height: extent * 2.3,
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
                      fontFamily: 'Urbanist',
                      fontSize: cur ? widget.fontSize : widget.fontSize * .53,
                      letterSpacing: cur ? -widget.fontSize * .05 : -1,
                      color: cur ? t.text1 : t.text3.withValues(alpha: .5),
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

/// A time of day sheet: an hour wheel (00 to 23) and a minute wheel (00
/// to 59), every minute of the day. Returns minutes after midnight.
Future<int?> showTimeWheel(
  BuildContext context, {
  required String title,
  required int minutes,
}) {
  var hour = minutes ~/ 60;
  var minute = minutes % 60;
  String two(int v) => v.toString().padLeft(2, '0');
  return showBlinkSheet<int>(
    context,
    title: title,
    centerTitle: true,
    builder: (context) {
      final t = context.tokens;
      final short = MediaQuery.sizeOf(context).height < 420;
      final size = short ? 48.0 : 60.0;
      Widget wheel(int count, int initial, String unit, ValueChanged<int> on) =>
          Expanded(
            child: Column(
              children: [
                BlinkWheel(
                  count: count,
                  initial: initial,
                  fontSize: size,
                  semanticLabel: '$title $unit',
                  label: two,
                  onChanged: on,
                ),
                Text(unit, style: BlinkType.caption.copyWith(color: t.text2)),
              ],
            ),
          );
      return Column(
        children: [
          Row(
            children: [
              wheel(24, hour, 'hour', (v) => hour = v),
              Padding(
                padding: const EdgeInsets.only(bottom: 18),
                child: Text(
                  ':',
                  style: BlinkType.value.copyWith(
                    fontSize: size * .8,
                    color: t.text3,
                  ),
                ),
              ),
              wheel(60, minute, 'minute', (v) => minute = v),
            ],
          ),
          const SizedBox(height: 12),
          BlinkActionPill(
            label: 'Save',
            icon: Icons.check,
            onPressed: () => Navigator.of(context).pop(hour * 60 + minute),
          ),
        ],
      );
    },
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
              fontSize: 40,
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
          const SizedBox(height: 12),
          BlinkActionPill(
            label: 'Save',
            icon: Icons.check,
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
