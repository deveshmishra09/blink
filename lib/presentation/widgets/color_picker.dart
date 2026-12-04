import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import 'blink.dart';

const List<String> _swatches = [
  '#16a085',
  '#1abc9c',
  '#27ae60',
  '#2ecc71',
  '#2980b9',
  '#3498db',
  '#8e44ad',
  '#9b59b6',
  '#2c3e50',
  '#34495e',
  '#f39c12',
  '#e67e22',
  '#d35400',
  '#c0392b',
  '#e74c3c',
  '#7f8c8d',
  '#bdc3c7',
  '#ffffff',
  '#000000',
  '#f1c40f',
];

/// Colour field: a swatch that opens a picker sheet with a hex field and a
/// swatch grid (PRD Table 6.2 "Theme colour inputs").
class ColorField extends StatelessWidget {
  const ColorField({
    required this.label,
    required this.hex,
    required this.onChanged,
    super.key,
  });

  final String label;
  final String hex;
  final ValueChanged<String> onChanged;

  Future<void> _open(BuildContext context) async {
    final picked = await showColorPicker(context, label: label, hex: hex);
    if (picked != null) onChanged(picked);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return BlinkPressable(
      onTap: () => _open(context),
      semanticLabel: '$label $hex',
      child: Container(
        height: 56,
        padding: const EdgeInsets.fromLTRB(10, 0, 18, 0),
        decoration: BoxDecoration(
          color: t.tile,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: parseHex(hex),
                shape: BoxShape.circle,
                border: Border.all(color: t.lineStrong),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: BlinkType.label.copyWith(color: t.text1),
              ),
            ),
            Text(hex, style: BlinkType.caption.copyWith(color: t.text2)),
          ],
        ),
      ),
    );
  }
}

/// The picker sheet alone: a hex field and the swatch grid.
Future<String?> showColorPicker(
  BuildContext context, {
  required String label,
  required String hex,
}) => showModalBottomSheet<String>(
  context: context,
  isScrollControlled: true,
  useRootNavigator: true,
  builder: (_) => _PickerSheet(label: label, initial: hex),
);

class _Swatch extends StatelessWidget {
  const _Swatch({required this.color});

  final Color color;
  static const double size = 36;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: color,
      shape: BoxShape.circle,
      border: Border.all(color: Theme.of(context).colorScheme.outline),
    ),
  );
}

class _PickerSheet extends StatefulWidget {
  const _PickerSheet({required this.label, required this.initial});

  final String label;
  final String initial;

  @override
  State<_PickerSheet> createState() => _PickerSheetState();
}

class _PickerSheetState extends State<_PickerSheet> {
  late final TextEditingController _hex = TextEditingController(
    text: widget.initial,
  );

  @override
  void dispose() {
    _hex.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final valid = parseHex(_hex.text) != null;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          16,
          16,
          16 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(widget.label, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 16),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (final s in _swatches)
                  InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () => setState(() => _hex.text = s),
                    child: Semantics(
                      label: s,
                      selected: _hex.text.toLowerCase() == s,
                      child: _Swatch(color: parseHex(s)!),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _hex,
              decoration: InputDecoration(
                labelText: 'Hex',
                errorText: valid ? null : 'Use the form #rrggbb',
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: valid
                  ? () => Navigator.of(context).pop(_hex.text.toLowerCase())
                  : null,
              child: const Text('Done'),
            ),
          ],
        ),
      ),
    );
  }
}
