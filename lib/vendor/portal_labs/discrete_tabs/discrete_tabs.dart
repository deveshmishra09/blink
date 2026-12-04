// Adapted from portal_labs 0.38.0 (MIT, Copyright (c) 2026 Luis Portal).
// See ../README.md for the changes.

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// One tab of [DiscreteTabs].
class DiscreteTab {
  const DiscreteTab({
    required this.label,
    required this.icon,
    required this.activeColor,
  });

  /// Shown beside the icon when the tab is selected.
  final String label;
  final IconData icon;

  /// Icon and label colour of the selected tab.
  final Color activeColor;
}

/// Look of [DiscreteTabs].
class DiscreteTabsStyle {
  const DiscreteTabsStyle({
    this.backgroundColor = Colors.white,
    this.activeBackgroundColor,
    this.shadowColor,
    this.inactiveIconColor = Colors.black,
    this.borderRadius = const BorderRadius.all(Radius.circular(100)),
    this.extent = 56,
    this.iconSize = 24,
    this.padding = 16,
    this.labelStyle = const TextStyle(
      fontSize: 16,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.5,
    ),
  });

  /// Pill colour of an unselected tab.
  final Color backgroundColor;

  /// Pill colour of the selected tab (defaults to [backgroundColor]).
  final Color? activeBackgroundColor;

  /// Shadow under each pill; null draws none.
  final Color? shadowColor;
  final Color inactiveIconColor;
  final BorderRadiusGeometry borderRadius;

  /// Height of a pill (its width on a vertical rail).
  final double extent;
  final double iconSize;

  /// Space on each side of the icon (and label).
  final double padding;
  final TextStyle labelStyle;
}

/// The "Discrete Tabs" navigation: each tab is an icon; the selected one
/// grows into a pill with its label through a bounce.
class DiscreteTabs extends StatelessWidget {
  const DiscreteTabs({
    super.key,
    required this.tabs,
    required this.currentIndex,
    required this.onSelect,
    this.spacing = 10,
    this.fill = false,
    this.axis = Axis.horizontal,
    this.style = const DiscreteTabsStyle(),
  }) : assert(tabs.length > 0);

  final List<DiscreteTab> tabs;
  final int currentIndex;

  /// Called on every tap, the selected tab included.
  final ValueChanged<int> onSelect;
  final double spacing;

  /// Share the full width: the selected pill takes what the icons leave.
  final bool fill;

  /// [Axis.vertical] is an icon-only rail.
  final Axis axis;
  final DiscreteTabsStyle style;

  void _tap(int index) {
    if (index != currentIndex) HapticFeedback.selectionClick();
    onSelect(index);
  }

  @override
  Widget build(BuildContext context) {
    if (axis == Axis.vertical) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < tabs.length; i++) ...[
            if (i > 0) SizedBox(height: spacing),
            Expanded(
              child: _DiscreteTabItem(
                tab: tabs[i],
                isSelected: i == currentIndex,
                style: style,
                showLabel: false,
                onTap: () => _tap(i),
              ),
            ),
          ],
        ],
      );
    }
    if (!fill) {
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        clipBehavior: Clip.none,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < tabs.length; i++) ...[
              if (i > 0) SizedBox(width: spacing),
              _DiscreteTabItem(
                tab: tabs[i],
                isSelected: i == currentIndex,
                style: style,
                onTap: () => _tap(i),
              ),
            ],
          ],
        ),
      );
    }
    return LayoutBuilder(
      builder: (context, c) {
        final n = tabs.length;
        final free = c.maxWidth - spacing * (n - 1);
        // An unselected tab is an icon in a circle, unless the bar is so
        // narrow that the selected pill would be smaller than that.
        final icon = style.extent.clamp(0.0, free / (n + 1));
        final active = free - icon * (n - 1);
        return Row(
          children: [
            for (var i = 0; i < n; i++) ...[
              if (i > 0) SizedBox(width: spacing),
              _DiscreteTabItem(
                tab: tabs[i],
                isSelected: i == currentIndex,
                style: style,
                width: i == currentIndex ? active : icon,
                onTap: () => _tap(i),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _DiscreteTabItem extends StatelessWidget {
  const _DiscreteTabItem({
    required this.tab,
    required this.isSelected,
    required this.onTap,
    required this.style,
    this.width,
    this.showLabel = true,
  });

  final DiscreteTab tab;
  final bool isSelected;
  final VoidCallback onTap;
  final DiscreteTabsStyle style;
  final double? width;
  final bool showLabel;

  static const _bounce = Duration(milliseconds: 600);

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    final color = isSelected ? tab.activeColor : style.inactiveIconColor;
    final label = !isSelected || !showLabel
        ? const SizedBox.shrink()
        : TweenAnimationBuilder<double>(
            key: ValueKey(tab.label),
            tween: Tween(begin: still ? 1.0 : 0.0, end: 1.0),
            duration: const Duration(milliseconds: 400),
            curve: Curves.easeOutCubic,
            builder: (context, value, child) => Opacity(
              opacity: value,
              child: Transform.translate(
                offset: Offset(-10 * (1 - value), 0),
                child: child,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.only(left: 6),
              child: _ShimmerText(
                text: tab.label,
                style: style.labelStyle.copyWith(color: tab.activeColor),
                baseColor: tab.activeColor,
                highlightColor:
                    Color.lerp(tab.activeColor, Colors.white, 0.8) ??
                    Colors.white,
                still: still,
              ),
            ),
          );
    return Semantics(
      container: true,
      button: true,
      selected: isSelected,
      label: tab.label,
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: still ? Duration.zero : _bounce,
          curve: Curves.easeOutBack,
          width: width,
          height: showLabel ? style.extent : null,
          decoration: BoxDecoration(
            color: isSelected
                ? (style.activeBackgroundColor ?? style.backgroundColor)
                : style.backgroundColor,
            borderRadius: style.borderRadius,
            boxShadow: style.shadowColor == null
                ? null
                : [
                    BoxShadow(
                      color: style.shadowColor!,
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
          ),
          // The bounce overshoots, so for a moment a pill is narrower than
          // its content: clip rather than overflow.
          child: ClipRect(
            child: OverflowBox(
              minWidth: 0,
              maxWidth: double.infinity,
              // An icon-only tab centres its icon; the selected pill pads
              // it. (Not animated: the bounce would overshoot below zero.)
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: isSelected && showLabel ? style.padding : 0,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(tab.icon, size: style.iconSize, color: color),
                    ClipRect(
                      child: AnimatedSize(
                        duration: still ? Duration.zero : _bounce,
                        curve: Curves.easeOutBack,
                        alignment: Alignment.centerLeft,
                        child: label,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A label with one light sweep across it.
class _ShimmerText extends StatefulWidget {
  const _ShimmerText({
    required this.text,
    required this.style,
    required this.baseColor,
    required this.highlightColor,
    required this.still,
  });

  final String text;
  final TextStyle style;
  final Color baseColor;
  final Color highlightColor;
  final bool still;

  @override
  State<_ShimmerText> createState() => _ShimmerTextState();
}

class _ShimmerTextState extends State<_ShimmerText>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  );

  @override
  void initState() {
    super.initState();
    if (widget.still) {
      _controller.value = 1;
    } else {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = Text(
      widget.text,
      style: widget.style,
      maxLines: 1,
      overflow: TextOverflow.clip,
      softWrap: false,
    );
    return AnimatedBuilder(
      animation: _controller,
      child: text,
      builder: (context, child) => _controller.isCompleted
          ? child!
          : ShaderMask(
              blendMode: BlendMode.srcIn,
              shaderCallback: (bounds) => LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  widget.baseColor,
                  widget.highlightColor,
                  widget.baseColor,
                ],
                stops: const [0.35, 0.5, 0.65],
                transform: _SlidingGradientTransform(_controller.value),
              ).createShader(bounds),
              child: child,
            ),
    );
  }
}

class _SlidingGradientTransform extends GradientTransform {
  const _SlidingGradientTransform(this.offset);

  final double offset;

  @override
  Matrix4? transform(Rect bounds, {TextDirection? textDirection}) =>
      Matrix4.translationValues(bounds.width * (offset * 2 - 1), 0, 0);
}
