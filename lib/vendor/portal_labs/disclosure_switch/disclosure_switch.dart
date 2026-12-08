import 'package:flutter/physics.dart';
import 'package:material_ui/material_ui.dart';

/// A switch that "discloses" or reveals additional content when toggled on.
///
/// A header "island" holds the icon, title, an optional subtitle and the
/// switch; the content below opens with an under-damped spring (a small
/// bounce) and closes with a critically damped one.
///
/// Adapted from portal_labs (see ../README.md): colours, shape and the
/// switch come from the host app instead of `PortalTheme`.
class DisclosureSwitch extends StatefulWidget {
  /// Creates a [DisclosureSwitch].
  const DisclosureSwitch({
    super.key,
    required this.title,
    required this.value,
    required this.onChanged,
    required this.toggle,
    this.subtitle,
    this.icon,
    this.revealedChild,
    this.headerColor = const Color(0xFFF2F2F7),
    this.titleStyle,
    this.subtitleStyle,
    this.radius = 22,
    this.inset = 2.5,
    this.headerPadding = const EdgeInsets.symmetric(
      horizontal: 18,
      vertical: 16,
    ),
    this.revealedPadding = const EdgeInsets.only(
      left: 14,
      right: 20,
      top: 8,
      bottom: 24,
    ),
  });

  /// The primary label displayed for the switch.
  final String title;

  /// A line under the title.
  final String? subtitle;

  /// Whether the switch is toggled on.
  final bool value;

  /// Called with the new value; null disables the switch.
  final ValueChanged<bool>? onChanged;

  /// The switch drawn at the end of the header.
  final Widget toggle;

  /// Optional icon displayed to the left of the title.
  final Widget? icon;

  /// The widget to be revealed below the header when [value] is true.
  final Widget? revealedChild;

  /// Fill of the header island.
  final Color headerColor;
  final TextStyle? titleStyle;
  final TextStyle? subtitleStyle;

  /// Corner radius of the header island.
  final double radius;

  /// Space around the header island.
  final double inset;
  final EdgeInsetsGeometry headerPadding;
  final EdgeInsetsGeometry revealedPadding;

  @override
  State<DisclosureSwitch> createState() => _DisclosureSwitchState();
}

class _DisclosureSwitchState extends State<DisclosureSwitch>
    with SingleTickerProviderStateMixin {
  late final AnimationController _expand = AnimationController.unbounded(
    vsync: this,
    value: widget.value ? 1 : 0,
  );

  @override
  void didUpdateWidget(DisclosureSwitch oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value == oldWidget.value) return;
    final target = widget.value ? 1.0 : 0.0;
    if (MediaQuery.disableAnimationsOf(context)) {
      _expand.value = target;
      return;
    }
    // Different springs for opening and closing.
    final spring = widget.value
        ? const SpringDescription(mass: 1, stiffness: 250, damping: 12)
        : const SpringDescription(mass: 1, stiffness: 200, damping: 28);
    _expand.animateWith(
      SpringSimulation(spring, _expand.value, target, _expand.velocity),
    );
  }

  @override
  void dispose() {
    _expand.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final onChanged = widget.onChanged;
    final header = Padding(
      padding: EdgeInsets.all(widget.inset),
      child: Semantics(
        container: true,
        expanded: widget.revealedChild == null ? null : widget.value,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onChanged == null ? null : () => onChanged(!widget.value),
          child: Container(
            decoration: ShapeDecoration(
              color: widget.headerColor,
              shape: RoundedSuperellipseBorder(
                borderRadius: BorderRadius.circular(widget.radius),
              ),
            ),
            padding: widget.headerPadding,
            child: Row(
              children: [
                if (widget.icon != null) ...[
                  widget.icon!,
                  const SizedBox(width: 14),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        widget.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style:
                            widget.titleStyle ??
                            const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.5,
                            ),
                      ),
                      if (widget.subtitle != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 180),
                            layoutBuilder: (current, previous) =>
                                Stack(children: [...previous, ?current]),
                            child: Text(
                              widget.subtitle!,
                              key: ValueKey(widget.subtitle),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: widget.subtitleStyle,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 14),
                widget.toggle,
              ],
            ),
          ),
        ),
      ),
    );
    final revealed = widget.revealedChild;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        header,
        if (revealed != null)
          AnimatedBuilder(
            animation: _expand,
            builder: (context, child) {
              final t = _expand.value;
              // Closed: take no space and leave the rows out of the
              // semantics tree and hit testing.
              if (t <= 0.001 && !widget.value) return const SizedBox.shrink();
              return ClipRect(
                child: Align(
                  alignment: Alignment.topCenter,
                  heightFactor: t.clamp(0.0, 1.0),
                  child: Opacity(
                    opacity: t.clamp(0.0, 1.0),
                    child: FractionalTranslation(
                      translation: Offset(0, 0.15 * (1 - t)),
                      child: child,
                    ),
                  ),
                ),
              );
            },
            child: Padding(padding: widget.revealedPadding, child: revealed),
          ),
      ],
    );
  }
}
