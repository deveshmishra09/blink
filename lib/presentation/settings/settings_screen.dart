import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/settings.dart';
import '../../platform/ui_bridge.dart' show Permissions;
import '../../vendor/portal_labs/disclosure_switch/disclosure_switch.dart';
import '../about/about_screen.dart';
import '../edit.dart';
import '../home/widget_sheet.dart';
import '../providers.dart';
import '../shell.dart';
import '../theme.dart';
import '../widgets/blink.dart';
import '../widgets/toast.dart';
import 'battery_notes.dart';

/// Settings tab: behaviour, the highlight, then the phone (PRD FR-UI-5,
/// Study 6.2 General and System). Every change applies at once.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  /// Stop Blink: asks first, then stops the break service (FR-BG-18) and
  /// closes the app. Close, below it, only closes the screen.
  Future<void> _stop(BuildContext context, WidgetRef ref) async {
    final confirmed = await showBlinkSheet<bool>(
      context,
      title: 'Stop Blink?',
      message: 'Breaks stop until you open Blink or restart the phone.',
      builder: (context) => BlinkConfirmBar(
        cancelLabel: 'Cancel',
        onCancel: () => Navigator.of(context).pop(false),
        confirmLabel: 'Stop',
        onConfirm: () => Navigator.of(context).pop(true),
        destructive: true,
      ),
    );
    if (confirmed != true) return;
    // The service stops itself as it quits, often before its reply gets
    // back: never let a lost reply or an error keep Blink open.
    try {
      await ref
          .read(uiBridgeProvider)
          .quit()
          .timeout(const Duration(seconds: 2));
    } on Object catch (_) {
      // Quit is saved by the engine before the service stops.
    }
    await SystemNavigator.pop();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(savedSettingsProvider).value;
    if (d == null) return const Scaffold();
    final p = ref.watch(permissionsProvider).value;
    final popup = d.notificationType == NotificationType.popup;
    void edit(Settings Function(Settings) f) => ref.editSettings(f);
    final missing = p == null ? 0 : missingPermissions(p, d);
    final hiName = _name(d.highlightColor);
    return BlinkPage(
      title: 'Settings',
      root: true,
      children: [
        _WarnFirst(
          settings: d,
          onWarn: popup
              ? (v) => edit((s) => s.copyWith(immediatelyStartBreaks: !v))
              : null,
          snooze: BlinkListRow(
            icon: Icons.snooze,
            title: 'Snooze',
            subtitle: snoozeLabel(d),
            onTap: () => pushPage(context, const SnoozePage()),
            trailing: BlinkToggle(
              value: d.postponeBreakEnabled,
              semanticLabel: 'Snooze',
              onChanged: (v) =>
                  edit((s) => s.copyWith(postponeBreakEnabled: v)),
            ),
          ),
          skip: BlinkListRow(
            icon: Icons.skip_next,
            title: 'Skip',
            subtitle: 'Without rescheduling',
            trailing: BlinkToggle(
              value: d.skipBreakEnabled,
              semanticLabel: 'Skip',
              onChanged: (v) => edit((s) => s.copyWith(skipBreakEnabled: v)),
            ),
          ),
        ),
        BlinkList(
          children: [
            BlinkListRow(
              icon: Icons.stop_circle_outlined,
              title: 'End breaks early',
              subtitle: 'Slide to end',
              trailing: BlinkToggle(
                value: d.endBreakEnabled,
                semanticLabel: 'Allow ending break early',
                onChanged: (v) => edit((s) => s.copyWith(endBreakEnabled: v)),
              ),
            ),
            BlinkListRow(
              icon: Icons.smartphone,
              title: 'Screen time',
              subtitle: d.idleResetEnabled
                  ? 'Rest after ${durationLabel(d.idleResetLengthSeconds)}'
                  : 'Only pauses while away',
              onTap: () => pushPage(context, const ScreenTimePage()),
            ),
          ],
        ),
        const BlinkSection('Appearance'),
        BlinkList(
          children: [
            BlinkListRow(
              icon: Icons.brush,
              title: 'Highlight',
              subtitle: hiName,
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final (i, h) in HighlightColor.values.indexed) ...[
                    if (i > 0) const SizedBox(width: 8),
                    _HighlightCircle(
                      highlight: h,
                      selected: d.highlightColor == h,
                      onTap: () => edit((s) => s.copyWith(highlightColor: h)),
                    ),
                  ],
                ],
              ),
            ),
            BlinkListRow(
              icon: Icons.light_mode,
              title: 'Theme',
              subtitle: switch (d.appTheme) {
                AppTheme.light => 'Light',
                AppTheme.device => 'Device',
                AppTheme.dark => 'Dark',
              },
              trailing: BlinkSegmented<AppTheme>(
                options: const [
                  (AppTheme.light, 'Light'),
                  (AppTheme.device, 'Device'),
                  (AppTheme.dark, 'Dark'),
                ],
                icons: const [
                  Icons.light_mode,
                  Icons.smartphone,
                  Icons.dark_mode,
                ],
                value: d.appTheme,
                onChanged: (v) => edit((s) => s.copyWith(appTheme: v)),
              ),
            ),
          ],
        ),
        const BlinkSection('Phone'),
        BlinkList(
          children: [
            BlinkListRow(
              icon: Icons.restart_alt_rounded,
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
              icon: Icons.widgets_outlined,
              title: 'Home screen widgets',
              subtitle: 'Next break at a glance',
              onTap: () => showWidgetSheet(context, ref),
            ),
            BlinkListRow(
              icon: Icons.layers,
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
              icon: Icons.info,
              title: 'About Blink',
              subtitle: 'Version, licences, logs',
              onTap: () => pushPage(context, const AboutScreen()),
            ),
            const BlinkListRow(
              icon: Icons.logout_rounded,
              title: 'Close',
              subtitle: 'Breaks keep running',
              onTap: SystemNavigator.pop,
            ),
            BlinkListRow(
              icon: Icons.power_settings_new_rounded,
              title: 'Stop Blink',
              subtitle: 'No breaks until you open it',
              onTap: () => _stop(context, ref),
            ),
          ],
        ),
      ],
    );
  }
}

/// "Warn before breaks", the disclosure over Snooze and Skip. On, a break
/// is announced first (the strip, or the notification) and can be snoozed
/// or skipped from there; off, it begins at once and there is nothing to
/// snooze or skip. Notification breaks always announce themselves, so the
/// switch is locked on for them.
class _WarnFirst extends StatelessWidget {
  const _WarnFirst({
    required this.settings,
    required this.onWarn,
    required this.snooze,
    required this.skip,
  });

  final Settings settings;
  final ValueChanged<bool>? onWarn;
  final Widget snooze;
  final Widget skip;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final warn = !settings.immediatelyStartBreaks || onWarn == null;
    return BlinkCard(
      padding: EdgeInsets.zero,
      child: DisclosureSwitch(
        title: 'Warn before breaks',
        subtitle: onWarn == null
            ? 'Notifications always warn'
            : warn
            ? 'Snooze or skip it first'
            : 'Breaks begin at once',
        value: warn,
        onChanged: onWarn ?? (_) => _lockedWarn(context),
        icon: SizedBox(
          width: 22,
          height: 22,
          child: Icon(Icons.notifications_active, size: 20, color: t.text1),
        ),
        toggle: BlinkToggle(
          value: warn,
          semanticLabel: 'Warn before breaks',
          // Locked on for notification breaks, but drawn like any other
          // switch; a tap says why.
          onChanged: onWarn ?? (_) => _lockedWarn(context),
        ),
        headerColor: t.card,
        radius: BlinkRadii.inner - 3,
        inset: 2,
        headerPadding: const EdgeInsets.symmetric(
          horizontal: BlinkSpace.inset - 2,
          vertical: 12,
        ),
        revealedPadding: const EdgeInsets.symmetric(
          horizontal: BlinkSpace.inset,
        ),
        titleStyle: BlinkType.label.copyWith(color: t.text1),
        subtitleStyle: BlinkType.sub.copyWith(color: t.text2),
        revealedChild: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            snooze,
            Divider(height: 1, thickness: 1, color: t.divider),
            skip,
          ],
        ),
      ),
    );
  }
}

void _lockedWarn(BuildContext context) =>
    BlinkToast.info(context, 'Locked on', 'Popup type unlocks it');

String _name(HighlightColor h) => h.name[0].toUpperCase() + h.name.substring(1);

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
  !p.batteryExempt || p.batteryRestricted,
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
    return Semantics(
      container: true,
      inMutuallyExclusiveGroup: true,
      checked: selected,
      button: true,
      label: _name(highlight),
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              color: Color(highlight.argb),
              shape: BoxShape.circle,
              boxShadow: selected
                  ? [
                      BoxShadow(color: t.text1, spreadRadius: 4),
                      BoxShadow(color: t.card, spreadRadius: 2),
                    ]
                  : const [],
            ),
          ),
        ),
      ),
    );
  }
}

/// One row in a card: a label, sub-line and a toggle.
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
  Widget build(BuildContext context) => BlinkList(
    children: [
      BlinkListRow(
        title: title,
        subtitle: subtitle,
        enabled: onChanged != null,
        trailing: BlinkToggle(
          value: value,
          onChanged: onChanged,
          semanticLabel: title,
        ),
      ),
    ],
  );
}

/// A duration as a setpoint row with − / + and the wheel on tap.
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
    return BlinkCard(
      child: BlinkValueRow(
        label: label,
        value: v,
        unit: unit,
        enabled: enabled,
        onMinus: () =>
            ref.editSettings((s) => set(s, durationStep(seconds, -1))),
        onPlus: () => ref.editSettings((s) => set(s, durationStep(seconds, 1))),
        onTapValue: () async {
          final picked = await showDurationWheel(
            context,
            title: label,
            seconds: seconds,
          );
          if (picked != null) await ref.editSettings((s) => set(s, picked));
        },
      ),
    );
  }
}

const (String, String) _needsWarn = ('Needs a warning', 'Turn on Warn first');
const (String, String) _snoozeOff = ('Snooze is off', 'Turn it on to edit');
const (String, String) _neverReset = (
  'Never reset is on',
  'Turn it off to edit',
);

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
        BlinkExplain(
          why: immediate ? _needsWarn : null,
          child: ToggleCard(
            title: 'Snooze',
            subtitle: 'Postpone breaks when busy',
            value: on,
            onChanged: immediate
                ? null
                : (v) => ref.editSettings(
                    (s) => s.copyWith(postponeBreakEnabled: v),
                  ),
          ),
        ),
        BlinkExplain(
          why: on ? null : (immediate ? _needsWarn : _snoozeOff),
          child: DurationCard(
            label: 'Snooze for',
            seconds: d.postponeLengthSeconds,
            enabled: on,
            set: (s, v) => s.copyWith(postponeLengthSeconds: v),
          ),
        ),
        BlinkExplain(
          why: on ? null : (immediate ? _needsWarn : _snoozeOff),
          child: Opacity(
            opacity: on ? 1 : .45,
            child: BlinkCard(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Limit',
                    style: BlinkType.label.copyWith(color: t.text1),
                  ),
                  const SizedBox(height: 10),
                  BlinkSegmented<int>(
                    expand: true,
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
        ),
      ],
    );
  }
}

/// How Blink counts: only screen time. Time away pauses the countdown; a
/// long enough rest restarts it.
class ScreenTimePage extends ConsumerWidget {
  const ScreenTimePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(savedSettingsProvider).value!;
    final t = context.tokens;
    final resets = d.idleResetEnabled;
    Widget note(String text, {double top = 0}) => Padding(
      padding: EdgeInsets.fromLTRB(4, top, 4, 0),
      child: Text(text, style: BlinkType.sub.copyWith(color: t.text2)),
    );
    return BlinkPage(
      title: 'Screen time',
      back: true,
      children: [
        note(
          'Blink counts only while your phone is unlocked and in use. '
          'Locked time never counts, and a long enough rest starts the '
          'count again.',
        ),
        BlinkExplain(
          why: resets ? null : _neverReset,
          child: DurationCard(
            label: 'Away this long counts as a rest',
            seconds: d.idleResetLengthSeconds,
            enabled: resets,
            set: (s, v) => s.copyWith(idleResetLengthSeconds: v),
          ),
        ),
        ToggleCard(
          title: 'Never reset',
          subtitle: 'Only pause while away',
          value: !resets,
          onChanged: (v) =>
              ref.editSettings((s) => s.copyWith(idleResetEnabled: !v)),
        ),
        BlinkExplain(
          why: resets ? null : _neverReset,
          child: Opacity(
            opacity: resets ? 1 : .45,
            child: ToggleCard(
              title: 'Notify on rest',
              subtitle: 'Rested: count restarted',
              value: d.idleResetNotification,
              onChanged: resets
                  ? (v) => ref.editSettings(
                      (s) => s.copyWith(idleResetNotification: v),
                    )
                  : null,
            ),
          ),
        ),
        note(
          'Calls are never interrupted: a break waits for the call to end. '
          'After you unlock, a break that is due waits 30 s.',
          top: 4,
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
          subtitle: 'In the status notification and tile',
          value: d.trayTextEnabled,
          onChanged: (v) =>
              ref.editSettings((s) => s.copyWith(trayTextEnabled: v)),
        ),
        BlinkExplain(
          why: d.trayTextEnabled
              ? null
              : ('Status text is off', 'Turn it on to pick'),
          child: Opacity(
            opacity: d.trayTextEnabled ? 1 : .45,
            child: BlinkSegmented<TrayTextMode>(
              expand: true,
              options: const [
                (TrayTextMode.timeToNextBreak, 'To next break'),
                (TrayTextMode.timeSinceLastBreak, 'Since last break'),
              ],
              value: d.trayTextMode,
              onChanged: d.trayTextEnabled
                  ? (v) => ref.editSettings((s) => s.copyWith(trayTextMode: v))
                  : null,
            ),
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
    // Both states one size, so a row doesn't change shape when allowed.
    Widget state(bool granted, VoidCallback fix, String label) => SizedBox(
      width: 92,
      child: granted
          ? const BlinkChip(label: 'Allowed', done: true, onTap: null)
          : Semantics(
              label: 'Allow $label',
              child: BlinkChip(label: 'Allow', solid: true, onTap: fix),
            ),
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
                  icon: Icons.notifications,
                  title: 'Notifications',
                  subtitle: 'Status and reminders',
                  trailing: state(
                    p.notifications,
                    bridge.openNotificationSettings,
                    'Notifications',
                  ),
                ),
              BlinkListRow(
                icon: Icons.layers,
                title: 'Appear on top',
                subtitle: d.notificationType == NotificationType.popup
                    ? 'For popup breaks'
                    : 'Needed for popup breaks',
                trailing: state(
                  p.overlay,
                  bridge.openOverlaySettings,
                  'Appear over other apps',
                ),
              ),
              BlinkListRow(
                icon: Icons.battery_full,
                title: 'Battery',
                subtitle: p.batteryRestricted
                    ? 'Restricted: breaks can’t run'
                    : 'Lets Blink restart',
                trailing: state(
                  p.batteryExempt,
                  bridge.openBatterySettings,
                  'Unrestricted battery',
                ),
              ),
            ],
          ),
        BlinkCard(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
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
