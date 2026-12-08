import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/settings.dart';
import '../../domain/working_hours.dart';
import '../edit.dart';
import '../providers.dart';
import '../shell.dart';
import '../theme.dart';
import '../widgets/blink.dart';
import '../widgets/toast.dart';

/// Schedule tab: type, interval, length and the working week (PRD FR-UI-7,
/// Study 6.2 General "Breaks" and 6.3). Breaks are switched on and off
/// from Home; every day row opens its hours.
class ScheduleScreen extends ConsumerWidget {
  const ScheduleScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(savedSettingsProvider).value;
    if (d == null) return const Scaffold();
    final t = context.tokens;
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
      return BlinkExplain(
        why: enabled ? null : ('Popup breaks only', 'Pick Popup above'),
        child: BlinkValueRow(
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
        ),
      );
    }

    final today = Weekday.of(ref.read(clockProvider)());
    final hoursOn = d.workingHoursEnabled;
    return BlinkPage(
      title: 'Schedule',
      root: true,
      children: [
        BlinkCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              BlinkListRow(
                title: 'Type',
                trailing: BlinkSegmented<NotificationType>(
                  options: const [
                    (NotificationType.popup, 'Popup'),
                    (NotificationType.notification, 'Notification'),
                  ],
                  value: d.notificationType,
                  onChanged: (v) =>
                      edit((s) => s.copyWith(notificationType: v)),
                ),
              ),
              Divider(height: 1, thickness: 1, color: t.divider),
              duration(
                'Break every',
                d.breakFrequencySeconds,
                true,
                (s) => s.breakFrequencySeconds,
                (s, v) => s.copyWith(breakFrequencySeconds: v),
              ),
              Divider(height: 1, thickness: 1, color: t.divider),
              duration(
                'Break lasts',
                d.breakLengthSeconds,
                popup,
                (s) => s.breakLengthSeconds,
                (s, v) => s.copyWith(breakLengthSeconds: v),
              ),
            ],
          ),
        ),
        const BlinkSection('Working hours'),
        BlinkCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              BlinkListRow(
                icon: Icons.schedule,
                title: 'Work hours only',
                subtitle: 'Pause breaks outside',
                trailing: BlinkToggle(
                  value: hoursOn,
                  semanticLabel: 'Working hours',
                  onChanged: (v) =>
                      edit((s) => s.copyWith(workingHoursEnabled: v)),
                ),
              ),
              for (final day in Weekday.values) ...[
                Divider(height: 1, thickness: 1, color: t.divider),
                _DayRow(
                  day: day,
                  hours: d.hoursFor(day),
                  today: day == today,
                  dimmed: !hoursOn,
                  onTap: () => pushPage(context, DayPage(day: day)),
                ),
              ],
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Text(
            'Tap a day to change its hours',
            textAlign: TextAlign.center,
            style: BlinkType.sub.copyWith(color: t.text3),
          ),
        ),
      ],
    );
  }
}

/// A day of the week (`.day`): its name, a bar of its hours across the
/// day, the hours in words, a chevron.
class _DayRow extends StatelessWidget {
  const _DayRow({
    required this.day,
    required this.hours,
    required this.today,
    required this.dimmed,
    required this.onTap,
  });

  final Weekday day;
  final WorkingHours hours;
  final bool today;
  final bool dimmed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final off = !hours.enabled || hours.ranges.isEmpty;
    final text = off
        ? 'Off'
        : hours.ranges.length > 1
        ? '${hours.ranges.length} ranges'
        : '${hhmm(hours.ranges.first.fromMinutes)}–'
              '${hhmm(hours.ranges.first.toMinutes)}';
    final spoken = off
        ? 'no breaks'
        : hours.ranges
              .map((r) => '${hhmm(r.fromMinutes)} to ${hhmm(r.toMinutes)}')
              .join(', ');
    return Opacity(
      opacity: dimmed ? .45 : 1,
      child: Semantics(
        container: true,
        button: true,
        label: '${day.label}, $spoken',
        onTap: onTap,
        excludeSemantics: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 11),
            child: Row(
              children: [
                SizedBox(
                  width: 30,
                  child: Text(
                    day.label.substring(0, 3),
                    style: BlinkType.label.copyWith(
                      fontSize: 13,
                      color: off ? t.text3 : t.text1,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, c) => Container(
                      height: 8,
                      decoration: BoxDecoration(
                        color: t.muted,
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Stack(
                        children: [
                          if (!off)
                            for (final r in hours.ranges)
                              Positioned(
                                left: c.maxWidth * r.fromMinutes / 1440,
                                width:
                                    (c.maxWidth *
                                            (r.toMinutes - r.fromMinutes + 1) /
                                            1440)
                                        .clamp(8, c.maxWidth),
                                top: 0,
                                bottom: 0,
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    color: today ? t.highlight : t.solid,
                                    borderRadius: BorderRadius.circular(99),
                                  ),
                                ),
                              ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                SizedBox(
                  width: 74,
                  child: Text(
                    text,
                    textAlign: TextAlign.end,
                    maxLines: 1,
                    style: BlinkType.caption.copyWith(
                      color: off ? t.text3 : t.text2,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Icon(Icons.chevron_right, size: 20, color: t.text2),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// One working day: day picker, From / Until cards, add a range, copy.
/// Range edits wait in a draft until Save in the tray.
class DayPage extends ConsumerStatefulWidget {
  const DayPage({super.key, required this.day});

  final Weekday day;

  @override
  ConsumerState<DayPage> createState() => _DayPageState();
}

class _DayPageState extends ConsumerState<DayPage> {
  late Weekday _day = widget.day;

  /// The ranges being edited; null when they match what is saved. Ranges
  /// are saved only from the tray, and never while two overlap.
  List<WorkingHoursRange>? _draft;

  List<WorkingHoursRange> _saved(Settings d) => d.hoursFor(_day).ranges;

  bool _dirty(Settings d) => _draft != null && !_sameRanges(_draft!, _saved(d));

  void _edit(Settings d, List<WorkingHoursRange> next) {
    setState(() => _draft = _sameRanges(next, _saved(d)) ? null : next);
    final clash = firstOverlap(next);
    if (clash != null) {
      BlinkToast.warning(context, 'Ranges overlap', _clash(next, clash));
    }
  }

  void _add(Settings d, List<WorkingHoursRange> ranges) {
    final free = freeRange(ranges);
    if (free == null) {
      BlinkToast.warning(
        context,
        'No free time left',
        '${_day.label} is covered from 00:00 to 23:59.',
      );
      return;
    }
    _edit(d, [...ranges, free]);
  }

  Future<void> _save(Settings d) async {
    final draft = _draft;
    if (draft == null) return;
    final clash = firstOverlap(draft);
    if (clash != null) {
      BlinkToast.error(context, 'Not saved', _clash(draft, clash));
      return;
    }
    final sorted = [...draft]
      ..sort((a, b) => a.fromMinutes.compareTo(b.fromMinutes));
    await ref.editSettings(
      (s) => s.withDay(_day, s.hoursFor(_day).copyWith(ranges: sorted)),
    );
    if (!mounted) return;
    setState(() => _draft = null);
    BlinkToast.success(context, 'Hours saved', switch (sorted.length) {
      0 => '${_day.label} has no break hours',
      1 => '${_day.label}: ${_range(sorted.single)}',
      final n => '${_day.label} now has $n ranges',
    });
  }

  void _unsaved() => BlinkToast.warning(
    context,
    'Unsaved changes',
    'Save or discard ${_day.label} first',
  );

  Future<void> _copy(Settings d) async {
    if (_dirty(d)) return _unsaved();
    final chosen = await showBlinkSheet<Set<Weekday>>(
      context,
      title: 'Copy to days',
      message: '${_day.label} hours replace those of the days you pick.',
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
    final ranges = _draft ?? hours.ranges;
    final dirty = _dirty(d);
    Future<void> pick(int j, bool start) async {
      final r = ranges[j];
      final m = await showTimeWheel(
        context,
        title: start ? 'From' : 'Until',
        minutes: start ? r.fromMinutes : r.toMinutes,
      );
      if (m == null || !mounted) return;
      _edit(d, [...ranges]..[j] = start ? withStart(r, m) : withEnd(r, m));
    }

    return PopScope(
      canPop: !dirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _unsaved();
      },
      child: BlinkPage(
        title: _day.label,
        back: true,
        tray: _SaveTray(
          visible: dirty,
          message: '${_day.label} has unsaved changes',
          onDiscard: () => setState(() => _draft = null),
          onSave: () => _save(d),
        ),
        children: [
          _WeekCircles(
            selected: {_day},
            on: {
              for (final w in Weekday.values)
                if (d.hoursFor(w).enabled) w,
            },
            onTap: (w) {
              if (w == _day) return;
              if (dirty) return _unsaved();
              setState(() {
                _day = w;
                _draft = null;
              });
            },
          ),
          BlinkCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                BlinkListRow(
                  title: 'Breaks on ${_day.label}',
                  subtitle: !hours.enabled
                      ? 'Off'
                      : ranges.length == 1
                      ? '1 range'
                      : '${ranges.length} ranges',
                  trailing: BlinkToggle(
                    value: hours.enabled,
                    semanticLabel: 'Breaks on ${_day.label}',
                    onChanged: (v) => ref.editSettings(
                      (s) => s.withDay(
                        _day,
                        s.hoursFor(_day).copyWith(enabled: v),
                      ),
                    ),
                  ),
                ),
                for (var j = 0; j < ranges.length; j++) ...[
                  Divider(height: 1, thickness: 1, color: t.divider),
                  BlinkExplain(
                    why: hours.enabled ? null : _dayOff(_day),
                    child: Opacity(
                      opacity: hours.enabled ? 1 : .45,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        child: Row(
                          children: [
                            Expanded(
                              child: BlinkTimeBox(
                                label: 'From',
                                value: hhmm(ranges[j].fromMinutes),
                                onTap: hours.enabled
                                    ? () => pick(j, true)
                                    : null,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: BlinkTimeBox(
                                label: 'Until',
                                value: hhmm(ranges[j].toMinutes),
                                onTap: hours.enabled
                                    ? () => pick(j, false)
                                    : null,
                              ),
                            ),
                            if (ranges.length > 1) ...[
                              const SizedBox(width: 8),
                              BlinkCircleButton(
                                icon: Icons.close,
                                label: 'Remove range',
                                size: 32,
                                onPressed: hours.enabled
                                    ? () => _edit(d, [...ranges]..removeAt(j))
                                    : null,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          Row(
            children: [
              Expanded(
                child: BlinkExplain(
                  why: hours.enabled ? null : _dayOff(_day),
                  child: BlinkChip(
                    label: 'Add range',
                    icon: Icons.add,
                    solid: true,
                    onTap: hours.enabled ? () => _add(d, ranges) : null,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: BlinkChip(
                  label: 'Copy to days',
                  icon: Icons.copy,
                  onTap: () => _copy(d),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

bool _sameRanges(List<WorkingHoursRange> a, List<WorkingHoursRange> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

/// One line for a toast: where the later of two clashing ranges starts
/// inside the earlier one ("17:30 is inside 09:00–18:00").
String _clash(List<WorkingHoursRange> ranges, (int, int) clash) {
  final a = ranges[clash.$1];
  final b = ranges[clash.$2];
  final (early, late) = a.fromMinutes <= b.fromMinutes ? (a, b) : (b, a);
  return '${hhmm(late.fromMinutes)} is inside ${_range(early)}';
}

(String, String) _dayOff(Weekday day) =>
    ('${day.label} is off', 'Turn it on to edit');

String _range(WorkingHoursRange r) =>
    '${hhmm(r.fromMinutes)}–${hhmm(r.toMinutes)}';

/// Save and Discard in one confirm bar, shown only while a day has unsaved
/// ranges. Slides up from the foot; gone, it takes no touches.
class _SaveTray extends StatelessWidget {
  const _SaveTray({
    required this.visible,
    required this.onDiscard,
    required this.onSave,
    this.message,
  });

  final bool visible;
  final String? message;
  final VoidCallback onDiscard;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    const curve = Cubic(0.23, 1, 0.32, 1);
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 240);
    return IgnorePointer(
      ignoring: !visible,
      child: ExcludeSemantics(
        excluding: !visible,
        child: AnimatedSlide(
          offset: visible ? Offset.zero : const Offset(0, .4),
          duration: duration,
          curve: curve,
          child: AnimatedOpacity(
            opacity: visible ? 1 : 0,
            duration: duration,
            curve: curve,
            child: BlinkConfirmBar(
              message: message,
              cancelLabel: 'Discard',
              onCancel: onDiscard,
              confirmLabel: 'Save',
              onConfirm: onSave,
            ),
          ),
        ),
      ),
    );
  }
}

/// Seven day circles (`.week`), 36 px, spread edge to edge: solid when
/// the day has breaks, highlight when picked.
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
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        for (final w in Weekday.values)
          Semantics(
            container: true,
            button: true,
            selected: selected.contains(w),
            label: w.label,
            onTap: onTap == null ? null : () => onTap!(w),
            excludeSemantics: true,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onTap == null ? null : () => onTap!(w),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected.contains(w)
                      ? t.highlight
                      : on.contains(w)
                      ? t.solid
                      : t.muted,
                ),
                child: Text(
                  w.label.substring(0, 1),
                  style: BlinkType.label.copyWith(
                    fontSize: 12,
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
      const SizedBox(height: BlinkSpace.gap + 4),
      BlinkExplain(
        why: _chosen.isEmpty ? ('Pick a day first', 'Tap days above') : null,
        child: BlinkActionPill(
          label: 'Apply',
          icon: Icons.check,
          onPressed: _chosen.isEmpty
              ? null
              : () => Navigator.of(context).pop(_chosen),
        ),
      ),
    ],
  );
}
