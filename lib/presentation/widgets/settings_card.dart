import 'package:material_ui/material_ui.dart';

/// A settings card: title with an optional header switch and helper text,
/// then its controls (desktop `SettingsCard`, Study Table 6.2).
class SettingsCard extends StatelessWidget {
  const SettingsCard({
    required this.title,
    this.helper,
    this.value,
    this.onChanged,
    this.switchEnabled = true,
    this.children = const [],
    super.key,
  });

  final String title;
  final String? helper;

  /// The header switch; no switch when null.
  final bool? value;
  final ValueChanged<bool>? onChanged;
  final bool switchEnabled;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final header = Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: text.titleMedium),
              if (helper != null) ...[
                const SizedBox(height: 4),
                Text(
                  helper!,
                  style: text.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (value != null)
          Switch(value: value!, onChanged: switchEnabled ? onChanged : null),
      ],
    );
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            header,
            for (final child in children) ...[
              const SizedBox(height: 16),
              child,
            ],
          ],
        ),
      ),
    );
  }
}

/// A labelled row: label on the left, control on the right.
class LabeledField extends StatelessWidget {
  const LabeledField({
    required this.label,
    required this.child,
    this.enabled = true,
    super.key,
  });

  final String label;
  final Widget child;
  final bool enabled;

  @override
  Widget build(BuildContext context) => Opacity(
    opacity: enabled ? 1 : 0.5,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: 8),
        child,
      ],
    ),
  );
}

/// A switch row inside a card.
class SwitchRow extends StatelessWidget {
  const SwitchRow({
    required this.label,
    required this.value,
    required this.onChanged,
    this.enabled = true,
    super.key,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Opacity(
          opacity: enabled ? 1 : 0.5,
          child: Text(label, style: Theme.of(context).textTheme.bodyMedium),
        ),
      ),
      Switch(value: value, onChanged: enabled ? onChanged : null),
    ],
  );
}
