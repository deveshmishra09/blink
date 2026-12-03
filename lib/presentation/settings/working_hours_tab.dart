import 'package:material_ui/material_ui.dart';

import '../../domain/settings.dart';
import '../../domain/working_hours.dart';
import '../widgets/settings_card.dart';
import '../widgets/time_input.dart';
import 'settings_screen.dart';

/// Working Hours tab (PRD FR-UI-7, Study 6.3).
class WorkingHoursTab extends StatelessWidget {
  const WorkingHoursTab({
    required this.draft,
    required this.onChanged,
    super.key,
  });

  final Settings draft;
  final SettingsEdit onChanged;

  @override
  Widget build(BuildContext context) {
    final d = draft;
    final on = d.workingHoursEnabled && d.breaksEnabled;
    return SettingsTabBody(
      children: [
        SettingsCard(
          title: 'Working Hours',
          helper: 'Only show breaks during your configured work schedule.',
          value: d.workingHoursEnabled,
          switchEnabled: d.breaksEnabled,
          onChanged: (v) => onChanged(d.copyWith(workingHoursEnabled: v)),
          children: [
            for (final day in Weekday.values)
              _DayEditor(
                day: day,
                hours: d.hoursFor(day),
                enabled: on,
                onChanged: (h) => onChanged(d.withDay(day, h)),
                onCopy: (days) {
                  var next = d;
                  for (final target in days) {
                    next = next.withDay(target, d.hoursFor(day));
                  }
                  onChanged(next);
                },
              ),
          ],
        ),
      ],
    );
  }
}

class _DayEditor extends StatelessWidget {
  const _DayEditor({
    required this.day,
    required this.hours,
    required this.enabled,
    required this.onChanged,
    required this.onCopy,
  });

  final Weekday day;
  final WorkingHours hours;
  final bool enabled;
  final ValueChanged<WorkingHours> onChanged;
  final ValueChanged<Set<Weekday>> onCopy;

  void _setRange(int i, WorkingHoursRange r) =>
      onChanged(hours.copyWith(ranges: [...hours.ranges]..[i] = r));

  Future<void> _openCopy(BuildContext context) async {
    final chosen = await showModalBottomSheet<Set<Weekday>>(
      context: context,
      builder: (_) => _CopySheet(from: day),
    );
    if (chosen != null && chosen.isNotEmpty) onCopy(chosen);
  }

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: enabled ? 1 : 0.5,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Switch(
                key: ValueKey('day-${day.key}'),
                value: hours.enabled,
                onChanged: enabled
                    ? (v) => onChanged(hours.copyWith(enabled: v))
                    : null,
              ),
              const SizedBox(width: 8),
              Text(day.label, style: Theme.of(context).textTheme.titleSmall),
            ],
          ),
          if (hours.enabled)
            for (var i = 0; i < hours.ranges.length; i++)
              Padding(
                padding: const EdgeInsets.only(left: 8, top: 8),
                child: Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    TimeInput(
                      label: '${day.label} range ${i + 1} start',
                      precision: TimePrecision.minutes,
                      enabled: enabled,
                      seconds: hours.ranges[i].fromMinutes * 60,
                      onChanged: (s) =>
                          _setRange(i, withStart(hours.ranges[i], s ~/ 60)),
                    ),
                    const Text('to'),
                    TimeInput(
                      label: '${day.label} range ${i + 1} end',
                      precision: TimePrecision.minutes,
                      enabled: enabled,
                      seconds: hours.ranges[i].toMinutes * 60,
                      onChanged: (s) =>
                          _setRange(i, withEnd(hours.ranges[i], s ~/ 60)),
                    ),
                    if (i == 0) ...[
                      IconButton(
                        tooltip: 'Add range',
                        onPressed: enabled
                            ? () => onChanged(
                                hours.copyWith(
                                  ranges: [
                                    ...hours.ranges,
                                    defaultWorkingRange,
                                  ],
                                ),
                              )
                            : null,
                        icon: const Icon(Icons.add),
                      ),
                      IconButton(
                        tooltip: 'Copy to other days',
                        onPressed: enabled ? () => _openCopy(context) : null,
                        icon: const Icon(Icons.copy_outlined),
                      ),
                    ] else
                      IconButton(
                        tooltip: 'Remove range',
                        onPressed: enabled
                            ? () => onChanged(
                                hours.copyWith(
                                  ranges: [...hours.ranges]..removeAt(i),
                                ),
                              )
                            : null,
                        icon: const Icon(Icons.close),
                      ),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}

class _CopySheet extends StatefulWidget {
  const _CopySheet({required this.from});

  final Weekday from;

  @override
  State<_CopySheet> createState() => _CopySheetState();
}

class _CopySheetState extends State<_CopySheet> {
  final Set<Weekday> _chosen = {};

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Copy ranges to:',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          for (final day in Weekday.values)
            CheckboxListTile(
              title: Text(day.label),
              value: day == widget.from || _chosen.contains(day),
              onChanged: day == widget.from
                  ? null
                  : (v) => setState(
                      () => v! ? _chosen.add(day) : _chosen.remove(day),
                    ),
            ),
          FilledButton(
            onPressed: _chosen.isEmpty
                ? null
                : () => Navigator.of(context).pop(_chosen),
            child: const Text('Apply'),
          ),
        ],
      ),
    ),
  );
}
