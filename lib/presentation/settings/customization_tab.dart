import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/settings.dart';
import '../providers.dart';
import '../theme.dart';
import '../widgets/color_picker.dart';
import '../widgets/settings_card.dart';
import 'settings_screen.dart';

const Map<SoundType, String> soundLabels = {
  SoundType.none: 'None',
  SoundType.gong: 'Gong',
  SoundType.blip: 'Blip',
  SoundType.bloop: 'Bloop',
  SoundType.ping: 'Ping',
  SoundType.scifi: 'Sci-fi',
};

/// Customization tab: Theme, Audio, Backdrop (Study 6.2, PRD FR-UI-8).
class CustomizationTab extends ConsumerWidget {
  const CustomizationTab({
    required this.draft,
    required this.onChanged,
    super.key,
  });

  final Settings draft;
  final SettingsEdit onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = draft;
    final popup = d.notificationType == NotificationType.popup;
    final background = parseHex(d.backgroundColor)!;
    final foreground = parseHex(d.textColor)!;
    final text = Theme.of(context).textTheme;
    return SettingsTabBody(
      children: [
        // The card is a live preview of the draft colours (Study 6.2).
        Card(
          color: background,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Theme',
                  style: text.titleMedium?.copyWith(color: foreground),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ColorField(
                      label: 'Primary color',
                      hex: d.backgroundColor,
                      onChanged: (v) =>
                          onChanged(d.copyWith(backgroundColor: v)),
                    ),
                    ColorField(
                      label: 'Text color',
                      hex: d.textColor,
                      onChanged: (v) => onChanged(d.copyWith(textColor: v)),
                    ),
                    TextButton(
                      style: TextButton.styleFrom(foregroundColor: foreground),
                      onPressed: () => onChanged(
                        d.copyWith(
                          backgroundColor: Settings.defaults.backgroundColor,
                          textColor: Settings.defaults.textColor,
                          backdropOpacity: Settings.defaults.backdropOpacity,
                        ),
                      ),
                      child: const Text('Reset'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        SettingsCard(
          title: 'Audio',
          children: [
            LabeledField(
              label: 'Break sound',
              child: Row(
                children: [
                  Expanded(
                    child: DropdownMenu<SoundType>(
                      key: const ValueKey('sound-type'),
                      expandedInsets: EdgeInsets.zero,
                      initialSelection: d.soundType,
                      onSelected: (v) {
                        if (v != null) onChanged(d.copyWith(soundType: v));
                      },
                      dropdownMenuEntries: [
                        for (final e in soundLabels.entries)
                          DropdownMenuEntry(value: e.key, label: e.value),
                      ],
                    ),
                  ),
                  if (d.soundType != SoundType.none)
                    IconButton(
                      tooltip: 'Play sound',
                      onPressed: () => ref
                          .read(uiBridgeProvider)
                          .previewSound(d.soundType, d.breakSoundVolume),
                      icon: const Icon(Icons.play_arrow),
                    ),
                ],
              ),
            ),
            _PercentSlider(
              label: 'Break sound volume',
              value: d.breakSoundVolume,
              min: 0,
              divisions: 100,
              onChanged: (v) => onChanged(d.copyWith(breakSoundVolume: v)),
            ),
            SwitchRow(
              label: 'Play sounds in silent and Do Not Disturb modes',
              value: d.playSoundsWhenSilenced,
              onChanged: (v) =>
                  onChanged(d.copyWith(playSoundsWhenSilenced: v)),
            ),
            Text(
              'Total silence still mutes sounds.',
              style: text.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        SettingsCard(
          title: 'Backdrop',
          helper:
              'Show a colored overlay behind break windows to limit '
              'distractions.',
          value: d.showBackdrop,
          switchEnabled: popup,
          onChanged: (v) => onChanged(d.copyWith(showBackdrop: v)),
          children: [
            _PercentSlider(
              label: 'Opacity',
              value: d.backdropOpacity,
              min: 0.2,
              divisions: 16,
              enabled: d.showBackdrop && popup,
              onChanged: (v) => onChanged(d.copyWith(backdropOpacity: v)),
            ),
          ],
        ),
      ],
    );
  }
}

/// Slider with "min%", value and "100%" labels, as desktop.
class _PercentSlider extends StatelessWidget {
  const _PercentSlider({
    required this.label,
    required this.value,
    required this.min,
    required this.divisions,
    required this.onChanged,
    this.enabled = true,
  });

  final String label;
  final double value;
  final double min;
  final int divisions;
  final ValueChanged<double> onChanged;
  final bool enabled;

  String _pct(double v) => '${(v * 100).round()}%';

  @override
  Widget build(BuildContext context) => LabeledField(
    label: label,
    enabled: enabled,
    child: Row(
      children: [
        Text(_pct(min)),
        Expanded(
          child: Slider(
            value: value.clamp(min, 1),
            min: min,
            divisions: divisions,
            label: _pct(value),
            semanticFormatterCallback: _pct,
            // Rounded to the step so saved values match the desktop's.
            onChanged: enabled
                ? (v) => onChanged((v * 100).round() / 100)
                : null,
          ),
        ),
        Text(_pct(value)),
      ],
    ),
  );
}
