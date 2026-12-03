import 'package:material_ui/material_ui.dart';

import '../../domain/settings.dart';
import '../../domain/working_hours.dart';
import '../../vendor/portal_labs/slot_picker_interaction/models/slot_picker_item.dart';
import '../../vendor/portal_labs/slot_picker_interaction/models/slot_picker_style.dart';
import '../../vendor/portal_labs/slot_picker_interaction/slot_picker_interaction.dart';
import '../widgets/settings_card.dart';
import 'settings_screen.dart';

TimeOfDay _time(int minutes) =>
    TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60);

int _minutes(TimeOfDay t) => t.hour * 60 + t.minute;

/// Working Hours tab (PRD FR-UI-7, Study 6.3), drawn with the vendored
/// portal_labs slot picker; BreakTimer's range rules are applied here.
class WorkingHoursTab extends StatelessWidget {
  const WorkingHoursTab({
    required this.draft,
    required this.onChanged,
    super.key,
  });

  final Settings draft;
  final SettingsEdit onChanged;

  void _setRanges(Weekday day, List<WorkingHoursRange> ranges) => onChanged(
    draft.withDay(day, draft.hoursFor(day).copyWith(ranges: ranges)),
  );

  Future<void> _openCopy(BuildContext context, Weekday day) async {
    final chosen = await showModalBottomSheet<Set<Weekday>>(
      context: context,
      builder: (_) => _CopySheet(from: day),
    );
    if (chosen == null || chosen.isEmpty) return;
    var next = draft;
    for (final target in chosen) {
      next = next.withDay(target, draft.hoursFor(day));
    }
    onChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    final d = draft;
    final on = d.workingHoursEnabled && d.breaksEnabled;
    final scheme = Theme.of(context).colorScheme;
    const days = Weekday.values;
    return SettingsTabBody(
      children: [
        SettingsCard(
          title: 'Working Hours',
          helper: 'Only show breaks during your configured work schedule.',
          value: d.workingHoursEnabled,
          switchEnabled: d.breaksEnabled,
          onChanged: (v) => onChanged(d.copyWith(workingHoursEnabled: v)),
          children: [
            SlotPickerInteraction(
              enabled: on,
              enableSmartValidation: false,
              // BreakTimer allows overlapping ranges.
              enableOverlapDetection: false,
              style: SlotPickerStyle(
                collapsedBackgroundColor: scheme.surfaceContainerLow,
                expandedBackgroundColor: scheme.surfaceContainerHigh,
                labelColor: scheme.onSurface,
                secondaryLabelColor: scheme.onSurfaceVariant,
                slotTextColor: scheme.onSurface,
                activeSwitchColor: scheme.primary,
                inactiveSwitchColor: scheme.outline,
                inputFillColor: scheme.surface,
                inputBorder: Border.all(color: scheme.outlineVariant),
                errorColor: scheme.error,
                dividerColor: scheme.outlineVariant,
                removeIconColor: scheme.onSurfaceVariant,
                removeButtonBackgroundColor: scheme.surfaceContainerHighest,
                addButtonColor: scheme.surfaceContainerHighest,
                shadows: const [],
              ),
              items: [
                for (final day in days)
                  SlotPickerItem(
                    title: day.label,
                    isEnabled: d.hoursFor(day).enabled,
                    slots: [
                      for (final r in d.hoursFor(day).ranges)
                        SlotRange(
                          startTime: _time(r.fromMinutes),
                          endTime: _time(r.toMinutes),
                        ),
                    ],
                  ),
              ],
              onItemToggle: (i, enabled) => onChanged(
                d.withDay(
                  days[i],
                  d.hoursFor(days[i]).copyWith(enabled: enabled),
                ),
              ),
              onAddSlot: (i) => _setRanges(days[i], [
                ...d.hoursFor(days[i]).ranges,
                defaultWorkingRange,
              ]),
              onRemoveSlot: (i, j) => _setRanges(
                days[i],
                [...d.hoursFor(days[i]).ranges]..removeAt(j),
              ),
              onSlotChanged: (i, j, range) {
                final ranges = [...d.hoursFor(days[i]).ranges];
                final old = ranges[j];
                final from = _minutes(range.startTime);
                ranges[j] = from != old.fromMinutes
                    ? withStart(old, from)
                    : withEnd(old, _minutes(range.endTime));
                _setRanges(days[i], ranges);
              },
              itemActionBuilder: (i) => IconButton(
                tooltip: 'Copy to other days',
                onPressed: () => _openCopy(context, days[i]),
                icon: const Icon(Icons.copy_outlined),
              ),
            ),
          ],
        ),
      ],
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
