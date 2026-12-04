import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/settings.dart';
import '../../domain/status.dart';
import '../edit.dart';
import '../layout.dart';
import '../providers.dart';
import '../shell.dart';
import '../theme.dart';
import '../widgets/blink.dart';

/// Home, layout A5 of v2-final (PRD FR-UI-10): header, title, the arc with
/// the interval under it, the main action and four cards.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  Timer? _tick;
  SoundType _lastSound = SoundType.gong;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  Future<void> _disable() async {
    final bridge = ref.read(uiBridgeProvider);
    final choice = await showBlinkSheet<int>(
      context,
      title: 'Disable breaks',
      message:
          'Blink keeps running and turns breaks back on when the time is up.',
      builder: (context) {
        Widget opt(String v, String unit, int result) => BlinkOptionTile(
          value: v,
          unit: unit,
          onTap: () => Navigator.of(context).pop(result),
        );
        return GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          mainAxisExtent: 74,
          children: [
            opt('30', 'minutes', 30),
            opt('1', 'hour', 60),
            opt('2', 'hours', 120),
            opt('4', 'hours', 240),
            opt('Rest of day', 'until midnight', 0),
            opt('Indefinitely', 'until you enable', -1),
          ],
        );
      },
    );
    switch (choice) {
      case null:
        return;
      case -1:
        await bridge.disableBreaks(null);
      case 0:
        await bridge.disableRestOfDay();
      case final minutes:
        await bridge.disableBreaks(minutes);
    }
  }

  void _toggleSound(Settings s) {
    if (s.soundType != SoundType.none) _lastSound = s.soundType;
    ref.editSettings(
      (d) => d.copyWith(
        soundType: d.soundType == SoundType.none ? _lastSound : SoundType.none,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final status = ref.watch(statusProvider);
    final settings = ref.watch(savedSettingsProvider).value;
    final t = context.tokens;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: switch ((status, settings)) {
          (AsyncData(value: final s), final Settings d) => _body(s, d),
          (AsyncError(:final error), _) => Center(
            child: Text(
              'Blink is not running: $error',
              style: BlinkType.body.copyWith(color: t.text2),
            ),
          ),
          _ => const Center(child: CircularProgressIndicator()),
        },
      ),
    );
  }

  Widget _body(Status s, Settings d) {
    final t = context.tokens;
    final bridge = ref.read(uiBridgeProvider);
    final now = ref.read(clockProvider)();
    final view = HomeView.of(s, d, now);
    final muted = d.soundType == SoundType.none;
    return Column(
      children: [
        SizedBox(
          height: 60,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              children: [
                if (s.breaksEnabled)
                  BlinkCircleButton(
                    icon: Icons.pause,
                    label: 'Disable breaks',
                    onPressed: _disable,
                  )
                else
                  BlinkCircleButton(
                    icon: Icons.play_arrow,
                    label: 'Enable breaks',
                    onPressed: bridge.enableBreaks,
                  ),
                Expanded(
                  child: Text(
                    'Blink',
                    textAlign: TextAlign.center,
                    style: BlinkType.action.copyWith(color: t.text1),
                  ),
                ),
                BlinkCircleButton(
                  icon: muted ? Icons.volume_off : Icons.volume_up,
                  label: muted ? 'Turn sound on' : 'Mute break sound',
                  onPressed: () => _toggleSound(d),
                ),
              ],
            ),
          ),
        ),
        Expanded(child: _content(s, d, view, now)),
      ],
    );
  }

  Widget _content(Status s, Settings d, HomeView view, DateTime now) {
    final t = context.tokens;
    final bridge = ref.read(uiBridgeProvider);
    final title = Padding(
      padding: const EdgeInsets.fromLTRB(0, 2, 0, 14),
      child: Semantics(
        header: true,
        liveRegion: true,
        child: Text(
          view.title,
          textAlign: TextAlign.center,
          style: BlinkType.title.copyWith(color: t.text1),
        ),
      ),
    );
    Widget hero({double? height = 254}) => BlinkCard(
      padding: EdgeInsets.zero,
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              BlinkArc(
                fraction: view.fraction,
                value: view.value,
                caption: view.caption,
                mode: view.mode,
              ),
              Transform.translate(
                offset: const Offset(0, -12),
                child: _IntervalRow(settings: d, view: view),
              ),
            ],
          ),
        ),
      ),
    );
    final action = !s.breaksEnabled
        ? BlinkActionPill(
            label: 'Enable',
            icon: Icons.power_settings_new,
            onPressed: bridge.enableBreaks,
          )
        : s.canStartBreakNow
        ? BlinkActionPill(
            label: 'Start break now',
            icon: Icons.play_arrow_rounded,
            quiet: s.outsideWorkingHours,
            onPressed: bridge.startBreakNow,
          )
        : null;
    final cards = _Cards(status: s, settings: d, now: now);
    final bottom = tabBarClearance(context);

    if (!context.isWide) {
      return ListView(
        controller: TabScroll.of(context),
        padding: EdgeInsets.fromLTRB(16, 0, 16, bottom),
        children: [
          title,
          const _PermissionNote(),
          hero(),
          const SizedBox(height: 10),
          ?action,
          const SizedBox(height: 10),
          cards,
        ],
      );
    }

    // Wide (landscape or tablet): the arc holds the left pane at full
    // height; title, action and cards scroll on the right.
    final landscape = context.layoutClass == LayoutClass.landscape;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 900),
        child: Padding(
          padding: EdgeInsets.fromLTRB(16, 0, 16, landscape ? 16 : 0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: landscape
                    ? hero(height: null)
                    : Column(children: [title, hero(height: 320)]),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ListView(
                  controller: TabScroll.of(context),
                  padding: EdgeInsets.only(bottom: landscape ? 0 : bottom),
                  children: [
                    if (landscape) title,
                    const _PermissionNote(),
                    ?action,
                    const SizedBox(height: 10),
                    cards,
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// What the hero shows for one status (v2-final Home states).
@immutable
final class HomeView {
  const HomeView({
    required this.title,
    required this.value,
    required this.caption,
    required this.mode,
    this.fraction = 0,
    this.resumesAt,
  });

  factory HomeView.of(Status s, Settings d, DateTime now) {
    if (s.havingBreak) {
      return const HomeView(
        title: 'Break in progress',
        value: 'Now',
        caption: 'break in progress',
        mode: ArcMode.resting,
      );
    }
    if (!s.breaksEnabled) {
      final until = s.disabledUntil;
      if (until == null) {
        return const HomeView(
          title: 'Breaks disabled',
          value: 'Off',
          caption: 'until you enable',
          mode: ArcMode.resting,
        );
      }
      final left = until.difference(now);
      // Measured against the shortest disable choice that holds it.
      final span = [30, 60, 120, 240]
          .map((m) => Duration(minutes: m))
          .firstWhere(
            (x) => x >= left,
            orElse: () => const Duration(hours: 24),
          );
      return HomeView(
        title: 'Disabled for ${minutesLabel(left)}',
        value: countdown(left),
        caption: 'until breaks resume',
        mode: ArcMode.muted,
        fraction: left.inSeconds / span.inSeconds,
        resumesAt: until,
      );
    }
    if (s.outsideWorkingHours) {
      final at = s.resumesAt;
      if (at == null) {
        return const HomeView(
          title: 'Outside working hours',
          value: 'Off',
          caption: 'no working hours set',
          mode: ArcMode.resting,
        );
      }
      final today = DateTime(now.year, now.month, now.day);
      final days = DateTime(at.year, at.month, at.day).difference(today).inDays;
      final when = switch (days) {
        0 => 'today',
        1 => 'tomorrow',
        _ => 'on ${Weekday.of(at).label}',
      };
      return HomeView(
        title: 'Outside working hours',
        value: '${at.hour}:${at.minute.toString().padLeft(2, '0')}',
        caption: 'breaks resume $when',
        mode: ArcMode.resting,
      );
    }
    final next = s.nextBreakAt;
    if (next != null) {
      final left = next.difference(now);
      final total = s.breakFrequencySeconds ?? d.breakFrequencySeconds;
      return HomeView(
        title: 'Next break at ${clockTime(next)}',
        value: countdown(left),
        caption: 'until your break',
        mode: ArcMode.counting,
        fraction: total == 0 ? 0 : left.inSeconds / total,
      );
    }
    return HomeView(
      title: s.headline,
      value: countdown(Duration(seconds: d.breakFrequencySeconds)),
      caption: 'between breaks',
      mode: ArcMode.resting,
    );
  }

  final String title;
  final String value;
  final String caption;
  final ArcMode mode;
  final double fraction;
  final DateTime? resumesAt;
}

/// − Every N min +, or "Resumes at" while disabled for a time.
class _IntervalRow extends ConsumerWidget {
  const _IntervalRow({required this.settings, required this.view});

  final Settings settings;
  final HomeView view;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final resumes = view.resumesAt;
    final disabled = view.mode != ArcMode.counting && resumes == null
        ? !settings.breaksEnabled
        : false;
    Widget middle(String top, String value) => Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          top,
          style: BlinkType.caption.copyWith(fontSize: 12.5, color: t.text2),
        ),
        Text(
          value,
          style: BlinkType.body.copyWith(
            fontSize: 15,
            height: 1.25,
            color: t.text1,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
    if (resumes != null) {
      return SizedBox(
        width: 232,
        height: 40,
        child: Center(child: middle('Resumes at', clockTime(resumes))),
      );
    }
    final f = settings.breakFrequencySeconds;
    void step(int dir) => ref.editSettings(
      (d) => d.copyWith(
        breakFrequencySeconds: durationStep(d.breakFrequencySeconds, dir),
      ),
    );
    return SizedBox(
      width: 232,
      height: 40,
      child: Row(
        children: [
          BlinkCircleButton(
            icon: Icons.remove,
            label: 'Shorter interval',
            size: 40,
            iconSize: 18,
            onPressed: disabled ? null : () => step(-1),
          ),
          Expanded(child: middle('Every', durationLabel(f))),
          BlinkCircleButton(
            icon: Icons.add,
            label: 'Longer interval',
            size: 40,
            iconSize: 18,
            onPressed: disabled ? null : () => step(1),
          ),
        ],
      ),
    );
  }
}

class _Cards extends ConsumerWidget {
  const _Cards({
    required this.status,
    required this.settings,
    required this.now,
  });

  final Status status;
  final Settings settings;
  final DateTime now;

  String _hours() {
    final d = settings;
    if (!d.workingHoursEnabled) return 'Off · any time';
    final today = d.hoursFor(Weekday.of(now));
    if (!today.enabled || today.ranges.isEmpty) return 'Not working today';
    final r = today.ranges.first;
    final more = today.ranges.length > 1 ? ' +${today.ranges.length - 1}' : '';
    return 'Today ${hhmm(r.fromMinutes)}–${hhmm(r.toMinutes)}$more';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = settings;
    final bridge = ref.read(uiBridgeProvider);
    final on = status.breaksEnabled;
    final until = status.disabledUntil;
    final t = context.tokens;
    void go(int tab) => ref.read(shellTabProvider.notifier).go(tab);
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      mainAxisExtent: 118,
      children: [
        BlinkBentoCard(
          icon: Icons.power_settings_new,
          title: 'Breaks',
          subtitle: on
              ? 'On · every ${durationLabel(d.breakFrequencySeconds)}'
              : until == null
              ? 'Off'
              : 'Off for ${minutesLabel(until.difference(now))}',
          highlighted: on,
          onTap: () => go(1),
          trailing: BlinkToggle(
            value: on,
            onHighlight: on,
            semanticLabel: 'Breaks',
            onChanged: (v) =>
                v ? bridge.enableBreaks() : bridge.disableBreaks(null),
          ),
        ),
        BlinkBentoCard(
          icon: Icons.schedule,
          title: 'Working hours',
          subtitle: _hours(),
          onTap: () => go(1),
          trailing: BlinkToggle(
            value: d.workingHoursEnabled,
            semanticLabel: 'Working hours',
            onChanged: on
                ? (v) => ref.editSettings(
                    (s) => s.copyWith(workingHoursEnabled: v),
                  )
                : null,
          ),
        ),
        BlinkBentoCard(
          icon: Icons.dark_mode,
          title: 'Smart breaks',
          subtitle: d.idleResetEnabled
              ? 'After ${durationLabel(d.idleResetLengthSeconds)} away'
              : 'Off',
          onTap: () => go(3),
          trailing: BlinkToggle(
            value: d.idleResetEnabled,
            semanticLabel: 'Smart breaks',
            onChanged: (v) =>
                ref.editSettings((s) => s.copyWith(idleResetEnabled: v)),
          ),
        ),
        BlinkBentoCard(
          icon: d.soundType == SoundType.none
              ? Icons.volume_off
              : Icons.volume_up,
          title: 'Sound',
          subtitle: soundLabels[d.soundType]!,
          onTap: () => go(2),
          trailing: Text(
            '${(d.breakSoundVolume * 100).round()}%',
            style: BlinkType.value.copyWith(fontSize: 20, color: t.text1),
          ),
        ),
      ],
    );
  }
}

/// Non-modal note for a missing permission (PRD FR-UI-4).
class _PermissionNote extends ConsumerWidget {
  const _PermissionNote();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(permissionsProvider).value;
    final d = ref.watch(savedSettingsProvider).value;
    if (p == null || d == null) return const SizedBox.shrink();
    final bridge = ref.read(uiBridgeProvider);
    final (String text, VoidCallback fix)? note =
        d.notificationType == NotificationType.popup && !p.overlay
        ? (
            'Popup breaks need permission to appear over other apps.',
            bridge.openOverlaySettings,
          )
        : !p.notifications
        ? (
            'Notifications are off, so the status line and notification '
                'breaks are hidden.',
            bridge.openNotificationSettings,
          )
        : null;
    if (note == null) return const SizedBox.shrink();
    final t = context.tokens;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: BlinkCard(
        padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
        child: Row(
          children: [
            Expanded(
              child: Text(
                note.$1,
                style: BlinkType.body.copyWith(fontSize: 13, color: t.text1),
              ),
            ),
            const SizedBox(width: 8),
            BlinkPressable(
              onTap: note.$2,
              semanticLabel: 'Fix',
              child: Container(
                height: 40,
                padding: const EdgeInsets.symmetric(horizontal: 18),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: t.solid,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  'Fix',
                  style: BlinkType.label.copyWith(color: t.onSolid),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
