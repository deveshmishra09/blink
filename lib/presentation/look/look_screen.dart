import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/settings.dart';
import '../edit.dart';
import '../providers.dart';
import '../shell.dart';
import '../theme.dart';
import '../widgets/blink.dart';
import '../widgets/color_picker.dart';

/// Break colour sets: background and text (the first is the default).
const List<(String, String, String)> colourSets = [
  ('Graphite', '#141414', '#f4f4f3'),
  ('Teal', '#16a085', '#ffffff'),
  ('Navy', '#2b3a55', '#ffffff'),
  ('Walnut', '#5b4636', '#ffffff'),
  ('Paper', '#e9e7e2', '#111111'),
];

const Map<SoundType, IconData> _soundIcons = {
  SoundType.none: Icons.volume_off_outlined,
  SoundType.gong: Icons.notifications_none,
  SoundType.blip: Icons.circle_outlined,
  SoundType.bloop: Icons.water_drop_outlined,
  SoundType.ping: Icons.auto_awesome_outlined,
  SoundType.scifi: Icons.graphic_eq,
};

/// Look tab: live preview, colours, backdrop, words and sound (PRD FR-UI-8,
/// Study 6.2 Customization and General title and message).
class LookScreen extends ConsumerWidget {
  const LookScreen({super.key});

  Future<void> _custom(BuildContext context, WidgetRef ref) async {
    await showBlinkSheet<void>(
      context,
      title: 'Custom colours',
      builder: (context) => Consumer(
        builder: (context, ref, _) {
          final d = ref.watch(savedSettingsProvider).value!;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ColorField(
                label: 'Primary color',
                hex: d.backgroundColor,
                onChanged: (v) =>
                    ref.editSettings((s) => s.copyWith(backgroundColor: v)),
              ),
              const SizedBox(height: 8),
              ColorField(
                label: 'Text color',
                hex: d.textColor,
                onChanged: (v) =>
                    ref.editSettings((s) => s.copyWith(textColor: v)),
              ),
              const SizedBox(height: 14),
              BlinkSolidButton(
                label: 'Reset',
                quiet: true,
                onPressed: () => ref.editSettings(
                  (s) => s.copyWith(
                    backgroundColor: Settings.defaults.backgroundColor,
                    textColor: Settings.defaults.textColor,
                    backdropOpacity: Settings.defaults.backdropOpacity,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(savedSettingsProvider).value;
    if (d == null) return const Scaffold();
    final t = context.tokens;
    final popup = d.notificationType == NotificationType.popup;
    final bg = d.backgroundColor.toLowerCase();
    final custom = !colourSets.any((c) => c.$2 == bg);
    return BlinkPage(
      title: 'Look',
      root: true,
      children: [
        _Preview(settings: d),
        BlinkCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Colours', style: BlinkType.label.copyWith(color: t.text1)),
              const SizedBox(height: 10),
              _SwatchRow(
                children: [
                  for (final (name, b, f) in colourSets)
                    _Swatch(
                      color: parseHex(b)!,
                      label: name,
                      selected: bg == b,
                      onTap: () => ref.editSettings(
                        (s) => s.copyWith(backgroundColor: b, textColor: f),
                      ),
                    ),
                  _Swatch(
                    color: custom ? parseHex(bg)! : t.raised,
                    label: 'Custom colours',
                    selected: custom,
                    icon: custom ? null : Icons.add,
                    onTap: () => _custom(context, ref),
                  ),
                ],
              ),
            ],
          ),
        ),
        BlinkCard(
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Backdrop',
                      style: BlinkType.label.copyWith(color: t.text1),
                    ),
                    Text(
                      'Dim the screen behind the break',
                      style: BlinkType.caption.copyWith(color: t.text2),
                    ),
                  ],
                ),
              ),
              BlinkToggle(
                value: d.showBackdrop,
                semanticLabel: 'Backdrop',
                onChanged: popup
                    ? (v) =>
                          ref.editSettings((s) => s.copyWith(showBackdrop: v))
                    : null,
              ),
            ],
          ),
        ),
        _LiveSlider(
          value: d.backdropOpacity,
          min: .2,
          enabled: d.showBackdrop && popup,
          label: 'Backdrop opacity',
          leading: Icon(Icons.circle_outlined, size: 20, color: t.text2),
          showPercent: true,
          onDone: (v) =>
              ref.editSettings((s) => s.copyWith(backdropOpacity: v)),
        ),
        _TextCard(
          label: 'Title',
          value: d.breakTitle,
          maxLength: Settings.maxTitleLength,
          big: true,
          onChanged: (v) => ref.editSettings((s) => s.copyWith(breakTitle: v)),
        ),
        _TextCard(
          label: 'Message',
          value: d.breakMessage,
          maxLength: Settings.maxMessageLength,
          hint: 'Enter your break message...',
          onChanged: (v) =>
              ref.editSettings((s) => s.copyWith(breakMessage: v)),
        ),
        BlinkCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Sound', style: BlinkType.label.copyWith(color: t.text1)),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (final e in soundLabels.entries)
                    Expanded(
                      child: _Scene(
                        icon: _soundIcons[e.key]!,
                        label: e.value,
                        on: d.soundType == e.key,
                        onTap: () {
                          ref.editSettings((s) => s.copyWith(soundType: e.key));
                          if (e.key != SoundType.none) {
                            ref
                                .read(uiBridgeProvider)
                                .previewSound(e.key, d.breakSoundVolume);
                          }
                        },
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        _LiveSlider(
          value: d.breakSoundVolume,
          label: 'Break sound volume',
          leading: Icon(Icons.volume_mute, size: 20, color: t.text2),
          trailing: Icon(Icons.volume_up, size: 20, color: t.text2),
          onDone: (v) {
            ref.editSettings((s) => s.copyWith(breakSoundVolume: v));
            if (d.soundType != SoundType.none) {
              ref.read(uiBridgeProvider).previewSound(d.soundType, v);
            }
          },
        ),
        BlinkCard(
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'In silent and Do Not Disturb',
                      style: BlinkType.label.copyWith(color: t.text1),
                    ),
                    Text(
                      d.playSoundsWhenSilenced
                          ? 'On · total silence still mutes sounds'
                          : 'Off · sounds follow your ringer',
                      style: BlinkType.caption.copyWith(color: t.text2),
                    ),
                  ],
                ),
              ),
              BlinkToggle(
                value: d.playSoundsWhenSilenced,
                semanticLabel: 'Play sounds in silent and Do Not Disturb modes',
                onChanged: (v) => ref.editSettings(
                  (s) => s.copyWith(playSoundsWhenSilenced: v),
                ),
              ),
            ],
          ),
        ),
        BlinkCard(
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Pause media during breaks',
                      style: BlinkType.label.copyWith(color: t.text1),
                    ),
                    Text(
                      d.pauseMediaDuringBreaks
                          ? 'On · music and video resume after the break'
                          : 'Off · media keeps playing',
                      style: BlinkType.caption.copyWith(color: t.text2),
                    ),
                  ],
                ),
              ),
              BlinkToggle(
                value: d.pauseMediaDuringBreaks,
                semanticLabel: 'Pause media during breaks',
                onChanged: (v) => ref.editSettings(
                  (s) => s.copyWith(pauseMediaDuringBreaks: v),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The break as it will look, in the user's colours.
class _Preview extends StatelessWidget {
  const _Preview({required this.settings});

  final Settings settings;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final bg = parseHex(settings.backgroundColor)!;
    final fg = parseHex(settings.textColor)!;
    final firstLine = settings.breakMessage.split('\n').take(2).join(' ');
    return Semantics(
      label: 'Preview of the break',
      child: Container(
        height: 168,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(BlinkTokens.radiusCard),
          border: Border.all(color: t.line),
        ),
        child: Stack(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  settings.breakTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: BlinkType.heading.copyWith(
                    fontSize: 20,
                    fontWeight: FontWeight.w300,
                    color: fg,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  firstLine,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: BlinkType.caption.copyWith(
                    color: fg.withValues(alpha: .65),
                  ),
                ),
              ],
            ),
            Positioned(
              left: 0,
              bottom: 6,
              width: 120,
              height: 4,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: Row(
                  children: [
                    Expanded(flex: 4, child: ColoredBox(color: t.highlight)),
                    Expanded(
                      flex: 6,
                      child: ColoredBox(color: fg.withValues(alpha: .12)),
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              right: 0,
              bottom: -4,
              child: Text(
                countdown(Duration(seconds: settings.breakLengthSeconds)),
                style: BlinkType.display.copyWith(
                  fontSize: 44,
                  letterSpacing: -2.2,
                  color: fg,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One row of swatches (`.swatches`): 40 px circles 8 apart, shrinking
/// together when the card is narrower than the row.
class _SwatchRow extends StatelessWidget {
  const _SwatchRow({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      final n = children.length;
      final size = ((c.maxWidth - 8 * (n - 1)) / n).clamp(24.0, 40.0);
      return Padding(
        // Room for the selection ring, which draws outside the circle.
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            for (var i = 0; i < n; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              SizedBox.square(dimension: size, child: children[i]),
            ],
          ],
        ),
      );
    },
  );
}

/// A colour set (`.swatches i`): a circle with a hairline inside; the
/// chosen one gets a 2 px ring in text colour, 2 px out.
class _Swatch extends StatelessWidget {
  const _Swatch({
    required this.color,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final Color color;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Semantics(
      container: true,
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            boxShadow: selected
                ? [
                    BoxShadow(color: t.text1, spreadRadius: 4),
                    BoxShadow(color: t.page, spreadRadius: 2),
                  ]
                : const [],
          ),
          foregroundDecoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: t.lineStrong),
          ),
          child: icon == null ? null : Icon(icon, size: 20, color: t.text1),
        ),
      ),
    );
  }
}

class _Scene extends StatelessWidget {
  const _Scene({
    required this.icon,
    required this.label,
    required this.on,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Semantics(
      container: true,
      button: true,
      selected: on,
      label: label,
      excludeSemantics: true,
      child: BlinkPressable(
        onTap: onTap,
        button: false,
        child: Column(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: on ? t.solid : t.raised,
              ),
              child: Icon(icon, size: 21, color: on ? t.onSolid : t.text1),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              style: BlinkType.caption.copyWith(
                fontSize: 11.5,
                color: on ? t.text1 : t.text2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A slider pill that follows the finger locally and saves on release,
/// rounded to whole percent like the desktop.
class _LiveSlider extends StatefulWidget {
  const _LiveSlider({
    required this.value,
    required this.label,
    required this.onDone,
    this.min = 0,
    this.enabled = true,
    this.leading,
    this.trailing,
    this.showPercent = false,
  });

  final double value;
  final String label;
  final ValueChanged<double> onDone;
  final double min;
  final bool enabled;
  final Widget? leading;
  final Widget? trailing;
  final bool showPercent;

  @override
  State<_LiveSlider> createState() => _LiveSliderState();
}

class _LiveSliderState extends State<_LiveSlider> {
  double? _drag;

  @override
  Widget build(BuildContext context) {
    final v = _drag ?? widget.value;
    final t = context.tokens;
    return Opacity(
      opacity: widget.enabled ? 1 : .45,
      child: BlinkSliderPill(
        value: v,
        min: widget.min,
        semanticLabel: widget.label,
        leading: widget.leading,
        trailing: widget.showPercent
            ? SizedBox(
                width: 40,
                child: Text(
                  '${(v * 100).round()}%',
                  textAlign: TextAlign.end,
                  style: BlinkType.caption.copyWith(
                    fontSize: 13,
                    color: t.text2,
                  ),
                ),
              )
            : widget.trailing,
        onChanged: widget.enabled
            ? (x) => setState(() => _drag = (x * 100).round() / 100)
            : null,
        onChangeEnd: widget.enabled
            ? (x) {
                widget.onDone((x * 100).round() / 100);
                setState(() => _drag = null);
              }
            : null,
      ),
    );
  }
}

/// An editable text card; saves after typing pauses.
class _TextCard extends StatefulWidget {
  const _TextCard({
    required this.label,
    required this.value,
    required this.maxLength,
    required this.onChanged,
    this.big = false,
    this.hint,
  });

  final String label;
  final String value;
  final int maxLength;
  final ValueChanged<String> onChanged;
  final bool big;
  final String? hint;

  @override
  State<_TextCard> createState() => _TextCardState();
}

class _TextCardState extends State<_TextCard> {
  late final TextEditingController _c = TextEditingController(
    text: widget.value,
  );
  final _focus = FocusNode();
  final _debounce = Debouncer();

  @override
  void didUpdateWidget(_TextCard old) {
    super.didUpdateWidget(old);
    if (!_focus.hasFocus && widget.value != _c.text) _c.text = widget.value;
  }

  @override
  void dispose() {
    _debounce.flush();
    _c.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final style = widget.big
        ? BlinkType.heading.copyWith(
            fontSize: 18,
            fontWeight: FontWeight.w300,
            color: t.text1,
          )
        : BlinkType.body.copyWith(height: 1.5, color: t.text1);
    return BlinkCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.label, style: BlinkType.caption.copyWith(color: t.text2)),
          TextField(
            controller: _c,
            focusNode: _focus,
            style: style,
            maxLength: widget.maxLength,
            minLines: widget.big ? 1 : 3,
            maxLines: widget.big ? 1 : 4,
            decoration: InputDecoration(
              filled: false,
              isDense: true,
              contentPadding: const EdgeInsets.only(top: 4),
              border: InputBorder.none,
              counterText: '',
              hintText: widget.hint,
              semanticCounterText: '',
            ),
            onChanged: (v) => _debounce(() => widget.onChanged(v)),
            onTapOutside: (_) => _focus.unfocus(),
          ),
        ],
      ),
    );
  }
}
