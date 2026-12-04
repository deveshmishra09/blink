import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/settings.dart';
import '../../domain/working_hours.dart';
import '../edit.dart';
import '../providers.dart';
import '../shell.dart';
import '../theme.dart';
import '../widgets/blink.dart';

/// Schedule tab: type, interval, length and the working week (PRD FR-UI-7,
/// Study 6.2 General "Breaks" and 6.3).
class ScheduleScreen extends ConsumerWidget {
  const ScheduleScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(savedSettingsProvider).value;
    if (d == null) return const Scaffold();
    final on = d.breaksEnabled;
    final popup = d.notificationType == NotificationType.popup;
    void edit(Settings Function(Settings) f) => ref.editSettings(f);

    Widget duration(
      String label,
      int seconds,
      bool enabled,
      int Function(Settings) get,
      Settings Function(Settings, int) set,
    ) {
      final (v, unit) = durationParts(seconds);
      return BlinkValueCard(
        label: label,
        value: v,
        unit: unit,
        enabled: enabled,
        onMinus: () => edit((s) => set(s, durationStep(get(s), -1))),
        onPlus: () => edit((s) => set(s, durationStep(get(s), 1))),
        onTapValue: () async {
          final picked = await showDurationWheel(
            context,
            title: label,
            seconds: seconds,
          );
          if (picked != null) edit((s) => set(s, picked));
        },
      );
    }

    return BlinkPage(
      title: 'Schedule',
      root: true,
      action: BlinkToggle(
        value: on,
        semanticLabel: 'Breaks',
        onChanged: (v) => edit((s) => s.copyWith(breaksEnabled: v)),
      ),
      children: [
        Opacity(
          opacity: on ? 1 : .45,
          child: BlinkSegmented<NotificationType>(
            options: const [
              (NotificationType.popup, 'Popup break'),
              (NotificationType.notification, 'Notification'),
            ],
            value: d.notificationType,
            onChanged: on
                ? (v) => edit((s) => s.copyWith(notificationType: v))
                : null,
          ),
        ),
        duration(
          'Break every',
          d.breakFrequencySeconds,
          on,
          (s) => s.breakFrequencySeconds,
          (s, v) => s.copyWith(breakFrequencySeconds: v),
        ),
        duration(
          'Break lasts',
          d.breakLengthSeconds,
          on && popup,
          (s) => s.breakLengthSeconds,
          (s, v) => s.copyWith(breakLengthSeconds: v),
        ),
        _WorkingHoursCard(settings: d),
      ],
    );
  }
}

class _WorkingHoursCard extends ConsumerWidget {
  const _WorkingHoursCard({required this.settings});

  final Settings settings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = settings;
    final t = context.tokens;
    final active = d.workingHoursEnabled && d.breaksEnabled;
    final today = Weekday.of(ref.read(clockProvider)());
    return BlinkCard(
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Working hours',
                      style: BlinkType.label.copyWith(color: t.text1),
                    ),
                    Text(
                      'Only show breaks during your work schedule',
                      style: BlinkType.caption.copyWith(color: t.text2),
                    ),
                  ],
                ),
              ),
              BlinkToggle(
                value: d.workingHoursEnabled,
                semanticLabel: 'Working hours',
                onChanged: d.breaksEnabled
                    ? (v) => ref.editSettings(
                        (s) => s.copyWith(workingHoursEnabled: v),
                      )
                    : null,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Opacity(
            opacity: active ? 1 : .45,
            child: Column(
              children: [
                for (final day in Weekday.values)
                  _DayBar(
                    day: day,
                    hours: d.hoursFor(day),
                    today: day == today,
                    onTap: active
                        ? () => pushPage(context, DayPage(day: day))
                        : null,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DayBar extends StatelessWidget {
  const _DayBar({
    required this.day,
    required this.hours,
    required this.today,
    required this.onTap,
  });

  final Weekday day;
  final WorkingHours hours;
  final bool today;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final summary = !hours.enabled || hours.ranges.isEmpty
        ? 'no breaks'
        : hours.ranges
              .map((r) => '${hhmm(r.fromMinutes)} to ${hhmm(r.toMinutes)}')
              .join(', ');
    return Semantics(
      container: true,
      button: onTap != null,
      label: '${day.label}, $summary',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          height: 28,
          child: Row(
            children: [
              SizedBox(
                width: 34,
                child: Text(
                  day.label.substring(0, 3),
                  style: BlinkType.caption.copyWith(
                    fontSize: 11,
                    color: today ? t.text1 : t.text3,
                  ),
                ),
              ),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, c) => Container(
                    height: 14,
                    decoration: BoxDecoration(
                      color: t.sunk,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Stack(
                      children: [
                        if (hours.enabled)
                          for (final r in hours.ranges)
                            Positioned(
                              left: c.maxWidth * r.fromMinutes / 1440,
                              width:
                                  (c.maxWidth *
                                          (r.toMinutes - r.fromMinutes + 1) /
                                          1440)
                                      .clamp(14, c.maxWidth),
                              top: 0,
                              bottom: 0,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: today ? t.highlight : t.solid,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                              ),
                            ),
                      ],
                    ),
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

/// One working day: day picker, From / Until cards, add a range, copy.
class DayPage extends ConsumerStatefulWidget {
  const DayPage({super.key, required this.day});

  final Weekday day;

  @override
  ConsumerState<DayPage> createState() => _DayPageState();
}

class _DayPageState extends ConsumerState<DayPage> {
  late Weekday _day = widget.day;

  void _ranges(List<WorkingHoursRange> ranges) => ref.editSettings(
    (s) => s.withDay(_day, s.hoursFor(_day).copyWith(ranges: ranges)),
  );

  Future<void> _copy(Settings d) async {
    final chosen = await showBlinkSheet<Set<Weekday>>(
      context,
      title: 'Copy to other days',
      message: '${_day.label} hours replace the hours of the days you pick.',
      builder: (_) => _CopyPicker(from: _day),
    );
    if (chosen == null || chosen.isEmpty) return;
    await ref.editSettings((s) {
      var next = s;
      for (final target in chosen) {
        next = next.withDay(target, s.hoursFor(_day));
      }
      return next;
    });
  }

  @override
  Widget build(BuildContext context) {
    final d = ref.watch(savedSettingsProvider).value;
    if (d == null) return const Scaffold();
    final t = context.tokens;
    final hours = d.hoursFor(_day);
    final ranges = hours.ranges;
    return BlinkPage(
      title: _day.label,
      back: true,
      children: [
        _WeekCircles(
          selected: {_day},
          on: {
            for (final w in Weekday.values)
              if (d.hoursFor(w).enabled) w,
          },
          onTap: (w) => setState(() => _day = w),
        ),
        BlinkCard(
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Breaks on ${_day.label}',
                      style: BlinkType.label.copyWith(color: t.text1),
                    ),
                  ),
                  BlinkToggle(
                    value: hours.enabled,
                    semanticLabel: 'Breaks on ${_day.label}',
                    onChanged: (v) => ref.editSettings(
                      (s) => s.withDay(
                        _day,
                        s.hoursFor(_day).copyWith(enabled: v),
                      ),
                    ),
                  ),
                ],
              ),
              for (var j = 0; j < ranges.length; j++) ...[
                const SizedBox(height: 8),
                Opacity(
                  opacity: hours.enabled ? 1 : .45,
                  child: Row(
                    children: [
                      Expanded(
                        child: _TimeCard(
                          label: 'From',
                          minutes: ranges[j].fromMinutes,
                          onTap: hours.enabled
                              ? () async {
                                  final m = await showTimeWheel(
                                    context,
                                    title: 'From',
                                    minutes: ranges[j].fromMinutes,
                                  );
                                  if (m == null) return;
                                  _ranges(
                                    [...ranges]..[j] = withStart(ranges[j], m),
                                  );
                                }
                              : null,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _TimeCard(
                          label: 'Until',
                          minutes: ranges[j].toMinutes,
                          onTap: hours.enabled
                              ? () async {
                                  final m = await showTimeWheel(
                                    context,
                                    title: 'Until',
                                    minutes: ranges[j].toMinutes,
                                  );
                                  if (m == null) return;
                                  _ranges(
                                    [...ranges]..[j] = withEnd(ranges[j], m),
                                  );
                                }
                              : null,
                          trailing: ranges.length > 1 && hours.enabled
                              ? BlinkCircleButton(
                                  icon: Icons.close,
                                  label: 'Remove range',
                                  size: 32,
                                  iconSize: 16,
                                  onPressed: () =>
                                      _ranges([...ranges]..removeAt(j)),
                                )
                              : null,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            BlinkChip(
              label: 'Add range',
              icon: Icons.add,
              solid: true,
              onTap: hours.enabled
                  ? () => _ranges([...ranges, defaultWorkingRange])
                  : null,
            ),
            BlinkChip(label: 'Copy to other days', onTap: () => _copy(d)),
          ],
        ),
      ],
    );
  }
}

class _TimeCard extends StatelessWidget {
  const _TimeCard({
    required this.label,
    required this.minutes,
    required this.onTap,
    this.trailing,
  });

  final String label;
  final int minutes;
  final VoidCallback? onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Container(
      padding: const EdgeInsets.only(right: 6),
      decoration: BoxDecoration(
        color: t.raised,
        borderRadius: BorderRadius.circular(BlinkTokens.radiusInner),
      ),
      child: Row(
        children: [
          Expanded(
            child: BlinkPressable(
              onTap: onTap,
              semanticLabel: '$label ${hhmm(minutes)}',
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 0, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: BlinkType.caption.copyWith(
                        fontSize: 11.5,
                        color: t.text2,
                      ),
                    ),
                    Text(
                      hhmm(minutes),
                      style: BlinkType.value.copyWith(color: t.text1),
                    ),
                  ],
                ),
              ),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// Seven day circles: solid when the day has breaks, highlight when picked.
class _WeekCircles extends StatelessWidget {
  const _WeekCircles({
    required this.selected,
    required this.on,
    required this.onTap,
  });

  final Set<Weekday> selected;
  final Set<Weekday> on;
  final ValueChanged<Weekday>? onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Row(
      children: [
        for (final w in Weekday.values)
          Expanded(
            child: Semantics(
              container: true,
              button: true,
              selected: selected.contains(w),
              label: w.label,
              excludeSemantics: true,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onTap == null ? null : () => onTap!(w),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2.5),
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      constraints: const BoxConstraints(maxHeight: 44),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: selected.contains(w)
                            ? t.highlight
                            : on.contains(w)
                            ? t.solid
                            : t.raised,
                      ),
                      child: Text(
                        w.label.substring(0, 1),
                        style: BlinkType.label.copyWith(
                          fontSize: 12.5,
                          color: selected.contains(w)
                              ? t.onHighlight
                              : on.contains(w)
                              ? t.onSolid
                              : t.text2,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _CopyPicker extends StatefulWidget {
  const _CopyPicker({required this.from});

  final Weekday from;

  @override
  State<_CopyPicker> createState() => _CopyPickerState();
}

class _CopyPickerState extends State<_CopyPicker> {
  final Set<Weekday> _chosen = {};

  @override
  Widget build(BuildContext context) => Column(
    children: [
      _WeekCircles(
        selected: _chosen,
        on: {widget.from},
        onTap: (w) {
          if (w == widget.from) return;
          setState(
            () => _chosen.contains(w) ? _chosen.remove(w) : _chosen.add(w),
          );
        },
      ),
      const SizedBox(height: 16),
      BlinkSolidButton(
        label: 'Apply',
        onPressed: _chosen.isEmpty
            ? null
            : () => Navigator.of(context).pop(_chosen),
      ),
    ],
  );
}
