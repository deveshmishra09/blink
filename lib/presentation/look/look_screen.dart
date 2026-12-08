import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/settings.dart';
import '../../platform/ui_bridge.dart' show UiBridge;
import '../../vendor/portal_labs/bloom_color_picker/bloom_color_picker.dart';
import '../../vendor/portal_labs/bloom_color_picker/models/bloom_color_picker_style.dart';
import '../edit.dart';
import '../providers.dart';
import '../shell.dart';
import '../theme.dart';
import '../widgets/blink.dart';
import '../widgets/toast.dart';

/// Break colour sets: background and text (the first is the default).
const List<(String, String, String)> colourSets = [
  ('Graphite', '#141414', '#f4f4f3'),
  ('Teal', '#16a085', '#ffffff'),
  ('Navy', '#2b3a55', '#ffffff'),
  ('Walnut', '#5b4636', '#ffffff'),
  ('Paper', '#e9e7e2', '#111111'),
];

/// Look tab: live preview, colours, backdrop, words and sound (PRD FR-UI-8,
/// Study 6.2 Customization and General title and message).
class LookScreen extends ConsumerWidget {
  const LookScreen({super.key});

  Future<void> _custom(BuildContext context) async {
    await showBlinkSheet<void>(
      context,
      title: 'Custom colours',
      message: 'Tap a colour, then pick from the bloom.',
      builder: (context) => const _CustomColours(),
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
        const BlinkSection('Colours'),
        BlinkCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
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
                    color: custom ? parseHex(bg)! : t.muted,
                    label: 'Custom colours',
                    selected: custom,
                    icon: custom ? null : Icons.add,
                    onTap: () => _custom(context),
                  ),
                ],
              ),
              Divider(height: 1, thickness: 1, color: t.divider),
              BlinkExplain(
                why: popup ? null : _popupOnly,
                child: BlinkListRow(
                  title: 'Backdrop',
                  subtitle: 'Dim the screen behind',
                  enabled: popup,
                  trailing: BlinkToggle(
                    value: d.showBackdrop,
                    semanticLabel: 'Backdrop',
                    onChanged: popup
                        ? (v) => ref.editSettings(
                            (s) => s.copyWith(showBackdrop: v),
                          )
                        : null,
                  ),
                ),
              ),
              Divider(height: 1, thickness: 1, color: t.divider),
              BlinkExplain(
                why: !popup
                    ? _popupOnly
                    : d.showBackdrop
                    ? null
                    : ('Backdrop is off', 'Turn it on to dim'),
                child: _LiveSlider(
                  value: d.backdropOpacity,
                  min: .2,
                  enabled: d.showBackdrop && popup,
                  label: 'Backdrop opacity',
                  leading: SizedBox(
                    width: 52,
                    child: Text(
                      'Opacity',
                      style: BlinkType.caption.copyWith(color: t.text2),
                    ),
                  ),
                  showPercent: true,
                  onDone: (v) =>
                      ref.editSettings((s) => s.copyWith(backdropOpacity: v)),
                ),
              ),
              Divider(height: 1, thickness: 1, color: t.divider),
              BlinkExplain(
                why: popup ? null : _popupOnly,
                child: BlinkListRow(
                  title: 'Mascot',
                  subtitle: 'Blinks as a break starts',
                  enabled: popup,
                  trailing: BlinkToggle(
                    value: d.breakMascot,
                    semanticLabel: 'Mascot at the start of a break',
                    onChanged: popup
                        ? (v) => ref.editSettings(
                            (s) => s.copyWith(breakMascot: v),
                          )
                        : null,
                  ),
                ),
              ),
            ],
          ),
        ),
        const BlinkSection('Words'),
        BlinkCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _TextField(
                label: 'Title',
                value: d.breakTitle,
                maxLength: Settings.maxTitleLength,
                big: true,
                onChanged: (v) =>
                    ref.editSettings((s) => s.copyWith(breakTitle: v)),
              ),
              Divider(height: 1, thickness: 1, color: t.divider),
              _TextField(
                label: 'Message',
                value: d.breakMessage,
                maxLength: Settings.maxMessageLength,
                hint: 'Enter your break message...',
                onChanged: (v) =>
                    ref.editSettings((s) => s.copyWith(breakMessage: v)),
              ),
            ],
          ),
        ),
        const BlinkSection('Sound'),
        const _SoundSection(),
      ],
    );
  }
}

/// The two colours of a custom break, each a Bloom picker.
class _CustomColours extends ConsumerWidget {
  const _CustomColours();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(savedSettingsProvider).value!;
    final t = context.tokens;
    final style = BloomColorPickerStyle(
      closedRadius: 16,
      bloomRadius: 96,
      pillBackgroundColor: t.muted,
      pillTextColor: t.text1,
      iconColor: t.text2,
      textStyle: BlinkType.caption.copyWith(fontSize: 12.5, color: t.text1),
    );
    Widget picker(String label, String hex, ValueChanged<String> set) =>
        BlinkListRow(
          title: label,
          trailing: BloomColorPicker(
            key: ValueKey(label),
            initialColor: parseHex(hex) ?? t.text1,
            style: style,
            colors: _bloomColours,
            onColorChanged: (c) => set(toHex(c)),
          ),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BlinkList(
          children: [
            picker(
              'Back',
              d.backgroundColor,
              (v) => ref.editSettings((s) => s.copyWith(backgroundColor: v)),
            ),
            picker(
              'Text',
              d.textColor,
              (v) => ref.editSettings((s) => s.copyWith(textColor: v)),
            ),
          ],
        ),
        const SizedBox(height: BlinkSpace.gap),
        BlinkConfirmBar(
          cancelLabel: 'Reset',
          onCancel: () => ref.editSettings(
            (s) => s.copyWith(
              backgroundColor: Settings.defaults.backgroundColor,
              textColor: Settings.defaults.textColor,
              backdropOpacity: Settings.defaults.backdropOpacity,
            ),
          ),
          confirmLabel: 'Done',
          onConfirm: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}

/// The bloom's petals: twelve hues around the wheel and a grey.
const List<Color> _bloomColours = [
  Color(0xFFE25C5C),
  Color(0xFFE2885C),
  Color(0xFFE2C35C),
  Color(0xFF9FD25C),
  Color(0xFF5CC98A),
  Color(0xFF5CC9C2),
  Color(0xFF5C9FE2),
  Color(0xFF5C6BE2),
  Color(0xFF8E5CE2),
  Color(0xFFC25CE2),
  Color(0xFFE25CA8),
  Color(0xFF8A8A8A),
];

/// One sound (`.row.snd`): a play glyph that fills its box, so it starts
/// on the content line like every other row's icon; the name; a tick.
/// How long each sound plays, so the row can turn back from pause to
/// play when it ends (the start cue of Blip and Gong).
const Map<SoundType, Duration> _soundLength = {
  SoundType.nudge: Duration(milliseconds: 940),
  SoundType.pop: Duration(milliseconds: 650),
  SoundType.chime: Duration(milliseconds: 1760),
  SoundType.blip: Duration(milliseconds: 720),
  SoundType.gong: Duration(milliseconds: 1720),
};

/// Sound: first how sound behaves (the Sound switch, the volume, silent
/// mode and media), then the sounds to pick from. With the switch off
/// the list rests, nothing ticked. A row plays its sound and turns to
/// pause; tapping it again stops it, and the next play starts at 0:00.
class _SoundSection extends ConsumerStatefulWidget {
  const _SoundSection();

  @override
  ConsumerState<_SoundSection> createState() => _SoundSectionState();
}

class _SoundSectionState extends ConsumerState<_SoundSection> {
  SoundType? _playing;
  Timer? _ends;
  late final UiBridge _bridge;

  @override
  void initState() {
    super.initState();
    _bridge = ref.read(uiBridgeProvider);
  }

  @override
  void dispose() {
    _ends?.cancel();
    if (_playing != null) _bridge.stopPreview();
    super.dispose();
  }

  void _play(SoundType type, double volume) {
    _ends?.cancel();
    _bridge.previewSound(type, volume);
    setState(() => _playing = type);
    _ends = Timer(_soundLength[type] ?? const Duration(seconds: 1), () {
      if (mounted) setState(() => _playing = null);
    });
  }

  void _stop() {
    _ends?.cancel();
    _bridge.stopPreview();
    setState(() => _playing = null);
  }

  @override
  Widget build(BuildContext context) {
    final d = ref.watch(savedSettingsProvider).value!;
    final t = context.tokens;
    final on = d.soundType != SoundType.none;
    if (on) lastSound = d.soundType;
    void edit(Settings Function(Settings) f) => ref.editSettings(f);
    final sounds = [
      for (final e in soundLabels.entries)
        if (e.key != SoundType.none) e,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BlinkCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              BlinkListRow(
                icon: on ? Icons.volume_up : Icons.volume_off,
                title: 'Break sound',
                subtitle: on ? soundLabels[d.soundType] : 'Off',
                trailing: BlinkToggle(
                  value: on,
                  semanticLabel: 'Break sound',
                  onChanged: (v) {
                    if (!v && _playing != null) _stop();
                    edit(
                      (s) =>
                          s.copyWith(soundType: v ? lastSound : SoundType.none),
                    );
                  },
                ),
              ),
              Divider(height: 1, thickness: 1, color: t.divider),
              BlinkExplain(
                why: on ? null : _soundOff,
                child: _LiveSlider(
                  value: d.breakSoundVolume,
                  enabled: on,
                  label: 'Break sound volume',
                  leading: Icon(Icons.volume_mute, size: 18, color: t.text2),
                  trailing: Icon(Icons.volume_up, size: 18, color: t.text2),
                  onDone: (v) {
                    edit((s) => s.copyWith(breakSoundVolume: v));
                    if (on) _play(d.soundType, v);
                  },
                ),
              ),
              Divider(height: 1, thickness: 1, color: t.divider),
              BlinkExplain(
                why: on ? null : _soundOff,
                child: BlinkListRow(
                  icon: Icons.notifications,
                  title: 'Play in silent mode',
                  subtitle: d.playSoundsWhenSilenced
                      ? 'On: total silence still mutes'
                      : 'Off: follows your ringer',
                  enabled: on,
                  trailing: BlinkToggle(
                    value: d.playSoundsWhenSilenced,
                    semanticLabel:
                        'Play sounds in silent and Do Not Disturb modes',
                    onChanged: on
                        ? (v) =>
                              edit((s) => s.copyWith(playSoundsWhenSilenced: v))
                        : null,
                  ),
                ),
              ),
              Divider(height: 1, thickness: 1, color: t.divider),
              BlinkListRow(
                icon: Icons.pause,
                title: 'Pause media',
                subtitle: 'Music and video stop',
                trailing: BlinkToggle(
                  value: d.pauseMediaDuringBreaks,
                  semanticLabel: 'Pause media during breaks',
                  onChanged: (v) =>
                      edit((s) => s.copyWith(pauseMediaDuringBreaks: v)),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: BlinkSpace.gap),
        BlinkExplain(
          why: on ? null : _soundOff,
          child: IgnorePointer(
            ignoring: !on,
            child: AnimatedOpacity(
              opacity: on ? 1 : .45,
              duration: const Duration(milliseconds: 180),
              child: BlinkCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final (i, e) in sounds.indexed) ...[
                      if (i > 0)
                        Divider(height: 1, thickness: 1, color: t.divider),
                      _SoundRow(
                        label: e.value,
                        enabled: on,
                        selected: on && d.soundType == e.key,
                        playing: _playing == e.key,
                        onTap: () {
                          if (_playing == e.key) return _stop();
                          if (d.soundType != e.key) {
                            edit((s) => s.copyWith(soundType: e.key));
                          }
                          _play(e.key, d.breakSoundVolume);
                        },
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

const (String, String) _popupOnly = (
  'Popup breaks only',
  'Pick Popup in Schedule',
);
const (String, String) _soundOff = ('Sound is off', 'Turn on Break sound');

/// One sound: a play glyph that turns into pause while it plays, the
/// name, a tick when chosen.
class _SoundRow extends StatefulWidget {
  const _SoundRow({
    required this.label,
    required this.enabled,
    required this.selected,
    required this.playing,
    required this.onTap,
  });

  final String label;
  final bool enabled;
  final bool selected;
  final bool playing;
  final VoidCallback onTap;

  @override
  State<_SoundRow> createState() => _SoundRowState();
}

class _SoundRowState extends State<_SoundRow>
    with SingleTickerProviderStateMixin {
  late final AnimationController _morph = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 220),
    value: widget.playing ? 1 : 0,
  );
  late final CurvedAnimation _curve = CurvedAnimation(
    parent: _morph,
    curve: const Cubic(0.23, 1, 0.32, 1),
  );

  @override
  void didUpdateWidget(_SoundRow old) {
    super.didUpdateWidget(old);
    if (old.playing == widget.playing) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _morph.value = widget.playing ? 1 : 0;
    } else if (widget.playing) {
      _morph.forward();
    } else {
      _morph.reverse();
    }
  }

  @override
  void dispose() {
    _curve.dispose();
    _morph.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Semantics(
      container: true,
      inMutuallyExclusiveGroup: true,
      checked: widget.selected,
      button: true,
      enabled: widget.enabled,
      label: 'Sound ${widget.label}',
      hint: widget.playing ? 'Playing, tap to stop' : null,
      onTap: widget.enabled ? widget.onTap : null,
      excludeSemantics: true,
      child: BlinkListRow(
        title: widget.label,
        vertical: 11,
        onTap: widget.onTap,
        leading: AnimatedIcon(
          icon: AnimatedIcons.play_pause,
          progress: _curve,
          size: 20,
          color: t.text1,
        ),
        trailing: BlinkCheck(on: widget.selected),
      ),
    );
  }
}

/// The break as it will look, in the user's colours. The preview is the
/// card's inner surface itself, so its corners sit 6 px inside the ring
/// like every other card's.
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
      child: BlinkCard(
        innerColor: bg,
        padding: const EdgeInsets.all(14),
        child: SizedBox(
          height: 122,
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
                bottom: 10,
                width: 110,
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
                bottom: -2,
                child: Text(
                  countdown(Duration(seconds: settings.breakLengthSeconds)),
                  style: BlinkType.display.copyWith(
                    fontSize: 40,
                    letterSpacing: -2,
                    color: fg,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One row of swatches (`.sw`): 33 px circles spread to both content
/// edges; on a wide card they keep a 14 px gap instead of spreading. The
/// first circle sits 4 px in, so the chosen one's ring meets the line.
class _SwatchRow extends StatelessWidget {
  const _SwatchRow({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      final wide = c.maxWidth > 360;
      return Padding(
        padding: const EdgeInsets.fromLTRB(4, 14, 0, 14),
        child: Row(
          mainAxisAlignment: wide
              ? MainAxisAlignment.start
              : MainAxisAlignment.spaceBetween,
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (wide && i > 0) const SizedBox(width: 14),
              SizedBox.square(dimension: 33, child: children[i]),
            ],
          ],
        ),
      );
    },
  );
}

/// A colour set: a circle with a hairline inside; the chosen one gets a
/// 2 px ring in text colour, 2 px out.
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
      onTap: onTap,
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
                    BoxShadow(color: t.card, spreadRadius: 2),
                  ]
                : const [],
          ),
          foregroundDecoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: Colors.black.withValues(alpha: .1),
              width: context.hairline,
            ),
          ),
          child: icon == null ? null : Icon(icon, size: 16, color: t.text1),
        ),
      ),
    );
  }
}

/// A slider row that follows the finger locally and saves on release,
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
      child: BlinkSlider(
        value: v,
        min: widget.min,
        semanticLabel: widget.label,
        leading: widget.leading,
        trailing: widget.showPercent
            ? SizedBox(
                width: 34,
                child: Text(
                  '${(v * 100).round()}%',
                  textAlign: TextAlign.end,
                  style: BlinkType.caption.copyWith(color: t.text2),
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

/// An editable field (`.fld`) inside the Words card; saves after typing
/// pauses. The title wraps to a second line rather than scrolling
/// sideways, so the field never slides while typing.
class _TextField extends StatefulWidget {
  const _TextField({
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
  State<_TextField> createState() => _TextFieldState();
}

class _TextFieldState extends State<_TextField> {
  late final TextEditingController _c = TextEditingController(
    text: widget.value,
  );
  final _focus = FocusNode();
  final _debounce = Debouncer();

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() {}));
  }

  @override
  void didUpdateWidget(_TextField old) {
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
        ? BlinkType.body.copyWith(fontSize: 14.5, color: t.text1)
        : BlinkType.body.copyWith(color: t.text1);
    final focused = _focus.hasFocus;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 11),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.label,
            style: BlinkType.sub.copyWith(
              color: focused ? t.text1 : t.text2,
              fontWeight: focused ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
          const SizedBox(height: 3),
          TextField(
            controller: _c,
            focusNode: _focus,
            style: style,
            maxLength: widget.maxLength,
            minLines: widget.big ? 1 : 2,
            maxLines: widget.big ? 2 : 4,
            keyboardType: TextInputType.multiline,
            textInputAction: widget.big
                ? TextInputAction.done
                : TextInputAction.newline,
            onSubmitted: widget.big ? (_) => _focus.unfocus() : null,
            decoration: InputDecoration(
              filled: false,
              isDense: true,
              isCollapsed: true,
              contentPadding: EdgeInsets.zero,
              border: InputBorder.none,
              counterText: '',
              hintText: widget.hint,
              hintStyle: style.copyWith(color: t.text3),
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
