import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/settings.dart';

enum TimePrecision { minutes, seconds }

/// Pure rules of the desktop `TimeInput` (Study 6.4).
abstract final class TimeSegments {
  static const List<int> maxima = [23, 59, 59];

  /// Seconds to [h, m, s].
  static List<int> split(int seconds) => [
    seconds ~/ 3600,
    seconds % 3600 ~/ 60,
    seconds % 60,
  ];

  /// Typed values are clamped per segment, then to 0..86399 in total.
  static int join(List<int> parts) {
    final h = parts[0].clamp(0, maxima[0]);
    final m = parts[1].clamp(0, maxima[1]);
    final s = parts.length > 2 ? parts[2].clamp(0, maxima[2]) : 0;
    return (h * 3600 + m * 60 + s).clamp(0, maxDurationSeconds);
  }

  /// Up and down steppers wrap within the segment, like the arrow keys.
  static int step(int seconds, int segment, int delta) {
    final parts = split(seconds);
    final range = maxima[segment] + 1;
    parts[segment] = (parts[segment] + delta) % range;
    if (parts[segment] < 0) parts[segment] += range;
    return join(parts);
  }
}

/// Segmented hh:mm(:ss) input (PRD Table 6.2 "Time inputs").
class TimeInput extends StatefulWidget {
  const TimeInput({
    required this.seconds,
    required this.onChanged,
    this.precision = TimePrecision.seconds,
    this.enabled = true,
    this.label,
    super.key,
  });

  final int seconds;
  final ValueChanged<int> onChanged;
  final TimePrecision precision;
  final bool enabled;

  /// Accessibility label for the whole control.
  final String? label;

  @override
  State<TimeInput> createState() => _TimeInputState();
}

class _TimeInputState extends State<TimeInput> {
  static const _units = ['h', 'm', 's'];
  late final List<TextEditingController> _controllers;
  late final List<FocusNode> _focus;

  int get _count => widget.precision == TimePrecision.seconds ? 3 : 2;

  @override
  void initState() {
    super.initState();
    _controllers = List.generate(3, (_) => TextEditingController());
    _focus = List.generate(3, (i) {
      final node = FocusNode();
      node.addListener(() {
        if (node.hasFocus) {
          _controllers[i].selection = TextSelection(
            baseOffset: 0,
            extentOffset: _controllers[i].text.length,
          );
        } else {
          _commit();
        }
      });
      return node;
    });
    _show(widget.seconds);
  }

  @override
  void didUpdateWidget(TimeInput old) {
    super.didUpdateWidget(old);
    if (old.seconds != widget.seconds && !_focus.any((f) => f.hasFocus)) {
      _show(widget.seconds);
    }
  }

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    for (final f in _focus) {
      f.dispose();
    }
    super.dispose();
  }

  void _show(int seconds) {
    final parts = TimeSegments.split(seconds);
    for (var i = 0; i < 3; i++) {
      _controllers[i].text = parts[i].toString().padLeft(2, '0');
    }
  }

  int _current() => TimeSegments.join([
    for (var i = 0; i < _count; i++) int.tryParse(_controllers[i].text) ?? 0,
  ]);

  void _commit() {
    final value = _current();
    _show(value);
    if (value != widget.seconds) widget.onChanged(value);
  }

  void _onTyped(int i, String text) {
    if (text.length == 2) {
      _commit();
      if (i + 1 < _count) _focus[i + 1].requestFocus();
    }
  }

  void _step(int i, int delta) {
    final value = TimeSegments.step(_current(), i, delta);
    _show(value);
    widget.onChanged(value);
  }

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyLarge
        ?.copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
    return Semantics(
      label: widget.label,
      child: Opacity(
        opacity: widget.enabled ? 1 : 0.5,
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var i = 0; i < _count; i++)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 56,
                    child: TextField(
                      key: ValueKey('time-segment-$i'),
                      controller: _controllers[i],
                      focusNode: _focus[i],
                      enabled: widget.enabled,
                      style: style,
                      textAlign: TextAlign.center,
                      keyboardType: TextInputType.number,
                      maxLength: 2,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: const InputDecoration(
                        counterText: '',
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 12,
                        ),
                      ),
                      onChanged: (t) => _onTyped(i, t),
                      onSubmitted: (_) => _commit(),
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _Stepper(
                        icon: Icons.keyboard_arrow_up,
                        tooltip: 'Increase ${_units[i]}',
                        onPressed: widget.enabled ? () => _step(i, 1) : null,
                      ),
                      _Stepper(
                        icon: Icons.keyboard_arrow_down,
                        tooltip: 'Decrease ${_units[i]}',
                        onPressed: widget.enabled ? () => _step(i, -1) : null,
                      ),
                    ],
                  ),
                  Text(_units[i], style: style),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _Stepper extends StatelessWidget {
  const _Stepper({required this.icon, required this.tooltip, this.onPressed});

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 32,
    height: 20,
    child: IconButton(
      padding: EdgeInsets.zero,
      iconSize: 18,
      tooltip: tooltip,
      onPressed: onPressed,
      icon: Icon(icon),
    ),
  );
}
