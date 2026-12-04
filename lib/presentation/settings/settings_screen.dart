import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/settings.dart';
import '../../platform/ui_bridge.dart' show Permissions;
import '../about/about_screen.dart';
import '../edit.dart';
import '../providers.dart';
import '../shell.dart';
import '../theme.dart';
import '../widgets/blink.dart';
import 'battery_notes.dart';

/// Settings tab: behaviour, the highlight, then the phone (PRD FR-UI-5,
/// Study 6.2 General and System). Every change applies at once.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _quit(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Quit Blink?'),
        content: const Text(
          'Breaks stop until you open Blink again or restart your device.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Quit'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await ref.read(uiBridgeProvider).quit();
    await SystemNavigator.pop();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(savedSettingsProvider).value;
    if (d == null) return const Scaffold();
    final t = context.tokens;
    final p = ref.watch(permissionsProvider).value;
    final immediate = d.immediatelyStartBreaks;
    final popup = d.notificationType == NotificationType.popup;
    void edit(Settings Function(Settings) f) => ref.editSettings(f);
    final missing = p == null ? 0 : missingPermissions(p, d);
    return BlinkPage(
      title: 'Settings',
      root: true,
      children: [
        BlinkList(
          children: [
            BlinkListRow(
              icon: Icons.snooze,
              title: 'Snooze',
              subtitle: snoozeLabel(d),
              enabled: !immediate,
              onTap: () => pushPage(context, const SnoozePage()),
              trailing: BlinkToggle(
                value: d.postponeBreakEnabled && !immediate,
                semanticLabel: 'Snooze',
                onChanged: immediate
                    ? null
                    : (v) => edit((s) => s.copyWith(postponeBreakEnabled: v)),
              ),
            ),
            BlinkListRow(
              icon: Icons.skip_next_outlined,
              title: 'Skip',
              subtitle: 'Without rescheduling',
              enabled: !immediate,
              trailing: BlinkToggle(
                value: d.skipBreakEnabled && !immediate,
                semanticLabel: 'Skip',
                onChanged: immediate
                    ? null
                    : (v) => edit((s) => s.copyWith(skipBreakEnabled: v)),
              ),
            ),
            BlinkListRow(
              icon: Icons.bolt_outlined,
              title: 'Immediately start breaks',
              subtitle: 'No reminder first',
              enabled: popup,
              trailing: BlinkToggle(
                value: immediate,
                semanticLabel: 'Immediately start breaks',
                onChanged: popup
                    ? (v) => edit((s) => s.copyWith(immediatelyStartBreaks: v))
                    : null,
              ),
            ),
            BlinkListRow(
              icon: Icons.visibility_outlined,
              title: 'Allow ending break early',
              subtitle: 'Slide to end',
              trailing: BlinkToggle(
                value: d.endBreakEnabled,
                semanticLabel: 'Allow ending break early',
                onChanged: (v) => edit((s) => s.copyWith(endBreakEnabled: v)),
              ),
            ),
            BlinkListRow(
              icon: Icons.dark_mode,
              title: 'Smart breaks',
              subtitle: d.idleResetEnabled
                  ? 'After ${durationLabel(d.idleResetLengthSeconds)} away'
                  : 'Off',
              onTap: () => pushPage(context, const SmartBreaksPage()),
            ),
          ],
        ),
        BlinkCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Highlight',
                style: BlinkType.label.copyWith(color: t.text1),
              ),
              Text(
                'Colours the dial, progress and anything that is on',
                style: BlinkType.caption.copyWith(color: t.text2),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (final h in HighlightColor.values)
                    _HighlightCircle(
                      highlight: h,
                      selected: d.highlightColor == h,
                      onTap: () => edit((s) => s.copyWith(highlightColor: h)),
                    ),
                ],
              ),
            ],
          ),
        ),
        BlinkCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Theme', style: BlinkType.label.copyWith(color: t.text1)),
              Text(
                'Light, dark, or as your phone is set',
                style: BlinkType.caption.copyWith(color: t.text2),
              ),
              const SizedBox(height: 12),
              BlinkSegmented<AppTheme>(
                options: const [
                  (AppTheme.light, 'Light'),
                  (AppTheme.device, 'Device'),
                  (AppTheme.dark, 'Dark'),
                ],
                value: d.appTheme,
                onChanged: (v) => edit((s) => s.copyWith(appTheme: v)),
              ),
            ],
          ),
        ),
        const BlinkSection('Phone'),
        BlinkList(
          children: [
            BlinkListRow(
              icon: Icons.power_settings_new,
              title: 'Start at boot',
              trailing: BlinkToggle(
                value: d.autoLaunch,
                semanticLabel: 'Start at boot',
                onChanged: (v) => edit((s) => s.copyWith(autoLaunch: v)),
              ),
            ),
            BlinkListRow(
              icon: Icons.smartphone,
              title: 'Status text',
              subtitle: d.trayTextEnabled ? _trayLabels[d.trayTextMode] : 'Off',
              onTap: () => pushPage(context, const StatusTextPage()),
            ),
            BlinkListRow(
              icon: Icons.layers_outlined,
              title: 'Permissions',
              onTap: () => pushPage(context, const PermissionsPage()),
              trailing: p == null
                  ? null
                  : missing == 0
                  ? const BlinkTag('All allowed')
                  : BlinkTag('$missing needed', highlighted: false),
            ),
          ],
        ),
        BlinkList(
          children: [
            BlinkListRow(
              icon: Icons.info_outline,
              title: 'About Blink',
              subtitle: 'Import, export, logs, licences',
              onTap: () => pushPage(context, const AboutScreen()),
            ),
            BlinkListRow(
              icon: Icons.logout,
              title: 'Quit',
              subtitle: 'Stop Blink until you open it again',
              onTap: () => _quit(context, ref),
            ),
          ],
        ),
      ],
    );
  }
}

const Map<TrayTextMode, String> _trayLabels = {
  TrayTextMode.timeToNextBreak: 'Time to next break',
  TrayTextMode.timeSinceLastBreak: 'Time since last break',
};

String snoozeLabel(Settings d) {
  final limit = d.postponeLimit == 0
      ? 'no limit'
      : '${d.postponeLimit} ${d.postponeLimit == 1 ? 'time' : 'times'}';
  return '${durationLabel(d.postponeLengthSeconds)} · $limit';
}

/// Permissions the current settings need and do not have.
int missingPermissions(Permissions p, Settings d) => [
  p.notificationsRequired && !p.notifications,
  d.notificationType == NotificationType.popup && !p.overlay,
  !p.batteryExempt,
].where((x) => x).length;

class _HighlightCircle extends StatelessWidget {
  const _HighlightCircle({
    required this.highlight,
    required this.selected,
    required this.onTap,
  });

  final HighlightColor highlight;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final name = highlight.name[0].toUpperCase() + highlight.name.substring(1);
    return Semantics(
      container: true,
      inMutuallyExclusiveGroup: true,
      checked: selected,
      button: true,
      label: name,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          width: 64,
          height: 64,
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: selected ? t.text1 : Colors.transparent,
              width: 2,
            ),
          ),
          child: Container(
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Color(highlight.argb),
              shape: BoxShape.circle,
            ),
            child: Text(
              name,
              style: BlinkType.label.copyWith(
                fontSize: 11,
                color: Color(highlight.onArgb),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A card with a label, sub-line and a toggle.
class ToggleCard extends StatelessWidget {
  const ToggleCard({
    super.key,
    required this.title,
    required this.value,
    required this.onChanged,
    this.subtitle,
  });

  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return BlinkCard(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: BlinkType.label.copyWith(color: t.text1)),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    style: BlinkType.caption.copyWith(color: t.text2),
                  ),
              ],
            ),
          ),
          BlinkToggle(value: value, onChanged: onChanged, semanticLabel: title),
        ],
      ),
    );
  }
}

/// A duration as a setpoint card with − / + and the wheel on tap.
class DurationCard extends ConsumerWidget {
  const DurationCard({
    super.key,
    required this.label,
    required this.seconds,
    required this.enabled,
    required this.set,
  });

  final String label;
  final int seconds;
  final bool enabled;
  final Settings Function(Settings, int) set;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (v, unit) = durationParts(seconds);
    return BlinkValueCard(
      label: label,
      value: v,
      unit: unit,
      enabled: enabled,
      onMinus: () => ref.editSettings((s) => set(s, durationStep(seconds, -1))),
      onPlus: () => ref.editSettings((s) => set(s, durationStep(seconds, 1))),
      onTapValue: () async {
        final picked = await showDurationWheel(
          context,
          title: label,
          seconds: seconds,
        );
        if (picked != null) await ref.editSettings((s) => set(s, picked));
      },
    );
  }
}

class SnoozePage extends ConsumerWidget {
  const SnoozePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(savedSettingsProvider).value!;
    final immediate = d.immediatelyStartBreaks;
    final on = d.postponeBreakEnabled && !immediate;
    final t = context.tokens;
    return BlinkPage(
      title: 'Snooze',
      back: true,
      children: [
        ToggleCard(
          title: 'Snooze',
          subtitle: 'Postpone breaks when busy',
          value: on,
          onChanged: immediate
              ? null
              : (v) => ref.editSettings(
                  (s) => s.copyWith(postponeBreakEnabled: v),
                ),
        ),
        DurationCard(
          label: 'Snooze for',
          seconds: d.postponeLengthSeconds,
          enabled: on,
          set: (s, v) => s.copyWith(postponeLengthSeconds: v),
        ),
        Opacity(
          opacity: on ? 1 : .45,
          child: BlinkCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Limit', style: BlinkType.label.copyWith(color: t.text1)),
                const SizedBox(height: 10),
                BlinkSegmented<int>(
                  options: [
                    for (var i = 1; i <= 5; i++) (i, '$i'),
                    (0, 'No limit'),
                  ],
                  value: d.postponeLimit,
                  onChanged: on
                      ? (v) => ref.editSettings(
                          (s) => s.copyWith(postponeLimit: v),
                        )
                      : null,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class SmartBreaksPage extends ConsumerWidget {
  const SmartBreaksPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(savedSettingsProvider).value!;
    final on = d.idleResetEnabled;
    return BlinkPage(
      title: 'Smart breaks',
      back: true,
      children: [
        ToggleCard(
          title: 'Smart breaks',
          subtitle:
              'Automatically detect natural breaks (screen off or locked) '
              'and reset the break timer.',
          value: on,
          onChanged: (v) =>
              ref.editSettings((s) => s.copyWith(idleResetEnabled: v)),
        ),
        DurationCard(
          label: 'Minimum idle time',
          seconds: d.idleResetLengthSeconds,
          enabled: on,
          set: (s, v) => s.copyWith(idleResetLengthSeconds: v),
        ),
        Opacity(
          opacity: on ? 1 : .45,
          child: ToggleCard(
            title: 'Show notification when break automatically detected',
            value: d.idleResetNotification,
            onChanged: on
                ? (v) => ref.editSettings(
                    (s) => s.copyWith(idleResetNotification: v),
                  )
                : null,
          ),
        ),
      ],
    );
  }
}

class StatusTextPage extends ConsumerWidget {
  const StatusTextPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(savedSettingsProvider).value!;
    return BlinkPage(
      title: 'Status text',
      back: true,
      children: [
        ToggleCard(
          title: 'Status text',
          subtitle:
              'Show timing information in the status notification and '
              'Quick Settings tile.',
          value: d.trayTextEnabled,
          onChanged: (v) =>
              ref.editSettings((s) => s.copyWith(trayTextEnabled: v)),
        ),
        Opacity(
          opacity: d.trayTextEnabled ? 1 : .45,
          child: BlinkSegmented<TrayTextMode>(
            options: [for (final e in _trayLabels.entries) (e.key, e.value)],
            value: d.trayTextMode,
            onChanged: d.trayTextEnabled
                ? (v) => ref.editSettings((s) => s.copyWith(trayTextMode: v))
                : null,
          ),
        ),
      ],
    );
  }
}

class PermissionsPage extends ConsumerWidget {
  const PermissionsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(permissionsProvider).value;
    final d = ref.watch(savedSettingsProvider).value!;
    final bridge = ref.read(uiBridgeProvider);
    final manufacturer = ref.watch(appVersionProvider).value?.manufacturer;
    final note = manufacturer == null ? null : manufacturerNote(manufacturer);
    final t = context.tokens;
    Widget state(bool granted, VoidCallback fix, String label) => granted
        ? const BlinkTag('Allowed')
        : BlinkCircleButton(
            icon: Icons.arrow_forward,
            label: 'Fix $label',
            style: BlinkCircleStyle.solid,
            size: 36,
            iconSize: 18,
            onPressed: fix,
          );
    return BlinkPage(
      title: 'Permissions',
      back: true,
      children: [
        if (p != null)
          BlinkList(
            children: [
              if (p.notificationsRequired)
                BlinkListRow(
                  icon: Icons.notifications_none,
                  title: 'Notifications',
                  subtitle: 'Status and break reminders',
                  trailing: state(
                    p.notifications,
                    bridge.openNotificationSettings,
                    'Notifications',
                  ),
                ),
              BlinkListRow(
                icon: Icons.layers_outlined,
                title: 'Appear over other apps',
                subtitle: d.notificationType == NotificationType.popup
                    ? 'Without it, breaks come as notifications'
                    : 'Needed for popup breaks',
                trailing: state(
                  p.overlay,
                  bridge.openOverlaySettings,
                  'Appear over other apps',
                ),
              ),
              BlinkListRow(
                icon: Icons.battery_full,
                title: 'Unrestricted battery',
                subtitle: 'Lets Blink restart itself',
                trailing: state(
                  p.batteryExempt,
                  bridge.openBatterySettings,
                  'Unrestricted battery',
                ),
              ),
            ],
          ),
        BlinkCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Extreme battery savers',
                style: BlinkType.label.copyWith(color: t.text1),
              ),
              const SizedBox(height: 6),
              for (final line in [?note, extremeSaverNote(manufacturer ?? '')])
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    line,
                    style: BlinkType.caption.copyWith(
                      height: 1.5,
                      color: t.text2,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
