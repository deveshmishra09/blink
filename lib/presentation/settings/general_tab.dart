import 'package:material_ui/material_ui.dart';

import '../../domain/settings.dart';
import '../widgets/settings_card.dart';
import '../widgets/time_input.dart';
import 'settings_screen.dart';

/// General tab: Breaks, Smart Breaks, Snooze, Skip, Advanced (Study 6.2).
class GeneralTab extends StatelessWidget {
  const GeneralTab({required this.draft, required this.onChanged, super.key});

  final Settings draft;
  final SettingsEdit onChanged;

  @override
  Widget build(BuildContext context) {
    final d = draft;
    final on = d.breaksEnabled;
    final popup = d.notificationType == NotificationType.popup;
    final immediate = d.immediatelyStartBreaks;
    final snoozeOn = d.postponeBreakEnabled && !immediate;
    return SettingsTabBody(
      children: [
        SettingsCard(
          title: 'Breaks',
          value: on,
          onChanged: (v) => onChanged(d.copyWith(breaksEnabled: v)),
          children: [
            LabeledField(
              label: 'Type',
              enabled: on,
              child: DropdownMenu<NotificationType>(
                key: const ValueKey('notification-type'),
                enabled: on,
                expandedInsets: EdgeInsets.zero,
                initialSelection: d.notificationType,
                onSelected: (v) {
                  if (v != null) onChanged(d.copyWith(notificationType: v));
                },
                dropdownMenuEntries: const [
                  DropdownMenuEntry(
                    value: NotificationType.popup,
                    label: 'Popup break',
                  ),
                  DropdownMenuEntry(
                    value: NotificationType.notification,
                    label: 'Simple notification',
                  ),
                ],
              ),
            ),
            LabeledField(
              label: 'Frequency',
              enabled: on,
              child: TimeInput(
                label: 'Frequency',
                seconds: d.breakFrequencySeconds,
                enabled: on,
                onChanged: (v) =>
                    onChanged(d.copyWith(breakFrequencySeconds: v)),
              ),
            ),
            LabeledField(
              label: 'Length',
              enabled: on && popup,
              child: TimeInput(
                label: 'Length',
                seconds: d.breakLengthSeconds,
                enabled: on && popup,
                onChanged: (v) => onChanged(d.copyWith(breakLengthSeconds: v)),
              ),
            ),
            LabeledField(
              label: 'Title',
              enabled: on,
              child: _TextSetting(
                key: const ValueKey('break-title'),
                value: d.breakTitle,
                enabled: on,
                maxLength: Settings.maxTitleLength,
                onChanged: (v) => onChanged(d.copyWith(breakTitle: v)),
              ),
            ),
            LabeledField(
              label: 'Message',
              enabled: on,
              child: _TextSetting(
                key: const ValueKey('break-message'),
                value: d.breakMessage,
                enabled: on,
                lines: 3,
                maxLength: Settings.maxMessageLength,
                hint: 'Enter your break message...',
                onChanged: (v) => onChanged(d.copyWith(breakMessage: v)),
              ),
            ),
          ],
        ),
        SettingsCard(
          title: 'Smart Breaks',
          helper:
              'Automatically detect natural breaks (screen off or locked) '
              'and reset the break timer.',
          value: d.idleResetEnabled,
          onChanged: (v) => onChanged(d.copyWith(idleResetEnabled: v)),
          children: [
            LabeledField(
              label: 'Minimum idle time',
              enabled: d.idleResetEnabled,
              child: TimeInput(
                label: 'Minimum idle time',
                seconds: d.idleResetLengthSeconds,
                enabled: d.idleResetEnabled,
                onChanged: (v) =>
                    onChanged(d.copyWith(idleResetLengthSeconds: v)),
              ),
            ),
            SwitchRow(
              label: 'Show notification when break automatically detected',
              value: d.idleResetNotification,
              enabled: d.idleResetEnabled,
              onChanged: (v) => onChanged(d.copyWith(idleResetNotification: v)),
            ),
          ],
        ),
        SettingsCard(
          title: 'Snooze',
          helper: 'Snoozing allows you to postpone breaks when busy.',
          value: snoozeOn,
          switchEnabled: !immediate,
          onChanged: (v) => onChanged(d.copyWith(postponeBreakEnabled: v)),
          children: [
            LabeledField(
              label: 'Length',
              enabled: snoozeOn,
              child: TimeInput(
                label: 'Snooze length',
                seconds: d.postponeLengthSeconds,
                enabled: snoozeOn,
                onChanged: (v) =>
                    onChanged(d.copyWith(postponeLengthSeconds: v)),
              ),
            ),
            LabeledField(
              label: 'Limit',
              enabled: snoozeOn,
              child: DropdownMenu<int>(
                key: const ValueKey('postpone-limit'),
                enabled: snoozeOn,
                expandedInsets: EdgeInsets.zero,
                initialSelection: d.postponeLimit,
                onSelected: (v) {
                  if (v != null) onChanged(d.copyWith(postponeLimit: v));
                },
                dropdownMenuEntries: [
                  for (var i = 1; i <= 5; i++)
                    DropdownMenuEntry(value: i, label: '$i'),
                  const DropdownMenuEntry(value: 0, label: 'No limit'),
                ],
              ),
            ),
          ],
        ),
        SettingsCard(
          title: 'Skip',
          helper: 'Allow skipping breaks entirely without rescheduling them.',
          value: d.skipBreakEnabled && !immediate,
          switchEnabled: !immediate,
          onChanged: (v) => onChanged(d.copyWith(skipBreakEnabled: v)),
        ),
        SettingsCard(
          title: 'Advanced',
          children: [
            SwitchRow(
              label: 'Immediately start breaks',
              value: immediate,
              enabled: popup,
              onChanged: (v) =>
                  onChanged(d.copyWith(immediatelyStartBreaks: v)),
            ),
            SwitchRow(
              label: 'Allow ending break early',
              value: d.endBreakEnabled,
              onChanged: (v) => onChanged(d.copyWith(endBreakEnabled: v)),
            ),
          ],
        ),
      ],
    );
  }
}

/// A text field that keeps its own controller across rebuilds.
class _TextSetting extends StatefulWidget {
  const _TextSetting({
    required this.value,
    required this.onChanged,
    required this.enabled,
    required this.maxLength,
    this.lines = 1,
    this.hint,
    super.key,
  });

  final String value;
  final ValueChanged<String> onChanged;
  final bool enabled;
  final int maxLength;
  final int lines;
  final String? hint;

  @override
  State<_TextSetting> createState() => _TextSettingState();
}

class _TextSettingState extends State<_TextSetting> {
  late final TextEditingController _c = TextEditingController(
    text: widget.value,
  );

  @override
  void didUpdateWidget(_TextSetting old) {
    super.didUpdateWidget(old);
    if (widget.value != _c.text) _c.text = widget.value;
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TextField(
    controller: _c,
    enabled: widget.enabled,
    minLines: widget.lines,
    maxLines: widget.lines,
    maxLength: widget.maxLength,
    decoration: InputDecoration(hintText: widget.hint, counterText: ''),
    onChanged: widget.onChanged,
  );
}
