import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/settings.dart';
import '../providers.dart';
import '../widgets/settings_card.dart';
import 'settings_screen.dart';

/// Manufacturer notes for services stopped by battery managers (FR-BG-20).
String? manufacturerNote(String manufacturer) =>
    switch (manufacturer.toLowerCase()) {
      'xiaomi' || 'redmi' || 'poco' =>
        'On Xiaomi devices, turn on Autostart for Blink in Security, '
            'Permissions.',
      'samsung' =>
        'On Samsung devices, add Blink to Never sleeping apps in Battery, '
            'Background usage limits.',
      'huawei' || 'honor' =>
        'On Huawei devices, set Blink to Manage manually in Battery, '
            'App launch, and allow all three options.',
      'oneplus' || 'oppo' || 'realme' || 'vivo' =>
        'On this device, allow Blink to run in the background in the '
            'battery settings for the app.',
      _ => null,
    };

/// Extreme battery savers pause every app the user has not allowed, and
/// unrestricted battery use does not exempt it; Android offers no way for
/// an app to add itself.
String extremeSaverNote(String manufacturer) =>
    switch (manufacturer.toLowerCase()) {
      'google' =>
        'Extreme Battery Saver pauses Blink unless you add it to Essential '
            'apps in Battery Saver settings.',
      'samsung' =>
        'Maximum power saving pauses Blink unless you add it to the apps '
            'allowed in that mode.',
      'xiaomi' || 'redmi' || 'poco' =>
        'Ultra battery saver pauses Blink unless you add it to the apps '
            'allowed in that mode.',
      _ =>
        'An extreme or ultra battery saver pauses Blink unless you add it '
            'to the apps that mode allows.',
    };

/// System tab: Start at boot, Status Text, Permissions, Background.
class SystemTab extends ConsumerWidget {
  const SystemTab({required this.draft, required this.onChanged, super.key});

  final Settings draft;
  final SettingsEdit onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = draft;
    final bridge = ref.read(uiBridgeProvider);
    final permissions = ref.watch(permissionsProvider).value;
    final manufacturer = ref.watch(appVersionProvider).value?.manufacturer;
    final note = manufacturer == null ? null : manufacturerNote(manufacturer);
    return SettingsTabBody(
      children: [
        SettingsCard(
          title: 'Start at boot',
          helper: 'Automatically start Blink when your device starts.',
          value: d.autoLaunch,
          onChanged: (v) => onChanged(d.copyWith(autoLaunch: v)),
        ),
        SettingsCard(
          title: 'Status Text',
          helper:
              'Show timing information in the status notification and '
              'Quick Settings tile.',
          value: d.trayTextEnabled,
          onChanged: (v) => onChanged(d.copyWith(trayTextEnabled: v)),
          children: [
            LabeledField(
              label: 'Text',
              enabled: d.trayTextEnabled,
              child: DropdownMenu<TrayTextMode>(
                key: const ValueKey('tray-text-mode'),
                enabled: d.trayTextEnabled,
                expandedInsets: EdgeInsets.zero,
                initialSelection: d.trayTextMode,
                onSelected: (v) {
                  if (v != null) onChanged(d.copyWith(trayTextMode: v));
                },
                dropdownMenuEntries: const [
                  DropdownMenuEntry(
                    value: TrayTextMode.timeToNextBreak,
                    label: 'Time to next break',
                  ),
                  DropdownMenuEntry(
                    value: TrayTextMode.timeSinceLastBreak,
                    label: 'Time since last break',
                  ),
                ],
              ),
            ),
          ],
        ),
        if (permissions != null)
          SettingsCard(
            title: 'Permissions',
            children: [
              if (permissions.notificationsRequired)
                _PermissionRow(
                  label: 'Notifications',
                  granted: permissions.notifications,
                  onFix: bridge.openNotificationSettings,
                ),
              _PermissionRow(
                label: 'Appear over other apps',
                granted: permissions.overlay,
                onFix: bridge.openOverlaySettings,
              ),
            ],
          ),
        if (permissions != null)
          SettingsCard(
            title: 'Background',
            helper:
                'Some devices stop apps running in the background. Allowing '
                'Blink to ignore battery optimisation lets it restart '
                'itself if it is stopped.',
            children: [
              _PermissionRow(
                label: 'Unrestricted battery use',
                granted: permissions.batteryExempt,
                onFix: bridge.openBatterySettings,
              ),
              if (note != null) Text(note),
              Text(extremeSaverNote(manufacturer ?? '')),
            ],
          ),
      ],
    );
  }
}

class _PermissionRow extends StatelessWidget {
  const _PermissionRow({
    required this.label,
    required this.granted,
    required this.onFix,
  });

  final String label;
  final bool granted;
  final VoidCallback onFix;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        Icon(
          granted ? Icons.check_circle : Icons.error_outline,
          color: granted ? scheme.primary : scheme.error,
        ),
        const SizedBox(width: 12),
        Expanded(child: Text(label)),
        if (granted)
          const Text('Allowed')
        else
          TextButton(onPressed: onFix, child: const Text('Fix')),
      ],
    );
  }
}
