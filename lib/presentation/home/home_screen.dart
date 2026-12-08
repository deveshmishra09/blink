import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/prompts.dart';
import '../../domain/settings.dart';
import '../../domain/status.dart';
import '../../platform/ui_bridge.dart' show Permissions, UiBridge;
import '../edit.dart';
import '../layout.dart';
import '../providers.dart';
import '../shell.dart';
import '../theme.dart';
import '../widgets/blink.dart';
import '../widgets/mascot.dart';
import '../widgets/toast.dart';
import 'prompts.dart';
import 'widget_sheet.dart';

/// Home, layout A5 of v2-final (PRD FR-UI-10): header, title, the arc with
/// the interval under it, the main action and four cards.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  Timer? _tick;

  /// The rate card on Home, while it waits for an answer.
  PromptKind? _card;
  bool _checking = false;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
    // Permissions load on open and are re-read on every resume: each new
    // reading is the moment to check whether a reminder is due.
    ref.listenManual(
      permissionsProvider,
      (_, next) => next.whenData((_) => _checkPrompts()),
      fireImmediately: true,
    );
  }

  /// Shows a due reminder (domain/prompts.dart has the rules). Battery is
  /// the sheet; rate is the card in portrait and the sheet in landscape,
  /// where Home has no room for it.
  Future<void> _checkPrompts() async {
    if (_checking || _card != null) return;
    _checking = true;
    try {
      final bridge = ref.read(uiBridgeProvider);
      final p = ref.read(permissionsProvider).value;
      if (p == null || !await ref.read(appInitializedProvider.future)) return;
      final now = ref.read(clockProvider)();
      final hasWidget = (await bridge.placedWidgets()).isNotEmpty;
      var state = recordOpen(await bridge.promptState(), now);
      if (hasWidget) state = notePlacedWidget(state);
      await bridge.savePromptState(state);
      final kind = duePrompt(
        state,
        now: now,
        batteryExempt: p.batteryExempt,
        batteryRestricted: p.batteryRestricted,
        hasWidget: hasWidget,
        canPinWidgets: await bridge.canPinWidgets(),
        onBreak: ref.read(statusProvider).value?.havingBreak ?? false,
      );
      // Only over Home itself, never over another tab or a sheet.
      if (kind == null ||
          !mounted ||
          ref.read(shellTabProvider) != 0 ||
          !(ModalRoute.of(context)?.isCurrent ?? true)) {
        return;
      }
      // The quiet ones take the card in portrait; battery always the sheet.
      if (kind != PromptKind.battery &&
          context.layoutClass != LayoutClass.landscape) {
        setState(() => _card = kind);
        return;
      }
      final answer = await showPromptSheet(context, kind);
      await _answer(kind, answer);
    } finally {
      _checking = false;
    }
  }

  Future<void> _answer(PromptKind kind, PromptAnswer answer) async {
    final bridge = ref.read(uiBridgeProvider);
    final now = ref.read(clockProvider)();
    await bridge.savePromptState(
      answerPrompt(await bridge.promptState(), kind, answer, now),
    );
    if (mounted && _card != null) setState(() => _card = null);
    if (answer != PromptAnswer.action) return;
    switch (kind) {
      case PromptKind.battery:
        await bridge.openBatterySettings();
      case PromptKind.widgets:
        if (mounted) await showWidgetSheet(context, ref);
      case PromptKind.rate:
        await bridge.openUrl(playUrl);
    }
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
      message: 'Blink turns them back on when the time is up.',
      builder: (context) {
        Widget opt(String v, String unit, int result) => BlinkOptionTile(
          value: v,
          unit: unit,
          onTap: () => Navigator.of(context).pop(result),
        );
        return GridView.count(
          crossAxisCount: MediaQuery.sizeOf(context).width > 520 ? 3 : 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          mainAxisExtent: 66,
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
    if (s.soundType != SoundType.none) lastSound = s.soundType;
    ref.editSettings(
      (d) => d.copyWith(
        soundType: d.soundType == SoundType.none ? lastSound : SoundType.none,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final status = ref.watch(statusProvider);
    final settings = ref.watch(savedSettingsProvider).value;
    final t = context.tokens;
    return Scaffold(
      body: switch ((status, settings)) {
        (AsyncData(value: final s), final Settings d) => _body(s, d),
        (AsyncError(:final error), _) => Center(
          child: Text(
            'Blink is not running: $error',
            style: BlinkType.body.copyWith(color: t.text2),
          ),
        ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }

  Widget _body(Status s, Settings d) {
    final bridge = ref.read(uiBridgeProvider);
    final now = ref.read(clockProvider)();
    final view = HomeView.of(s, d, now);
    final muted = d.soundType == SoundType.none;
    final insets = pageInsets(context);
    final top = MediaQuery.paddingOf(context).top;
    return Column(
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(insets.left, top, insets.right, 0),
          // Landscape has no height for a title line under the bar: the
          // status takes the bar's title instead (spoken as it changes).
          child: BlinkTopBar(
            title: context.layoutClass == LayoutClass.landscape
                ? view.title
                : 'Blink',
            leading: s.breaksEnabled
                ? BlinkCircleButton(
                    icon: Icons.pause,
                    label: 'Disable breaks',
                    onPressed: _disable,
                  )
                : BlinkCircleButton(
                    icon: Icons.play_arrow,
                    label: 'Enable breaks',
                    onPressed: bridge.enableBreaks,
                  ),
            trailing: BlinkCircleButton(
              icon: muted ? Icons.volume_off : Icons.volume_up,
              label: muted ? 'Turn sound on' : 'Mute break sound',
              onPressed: () => _toggleSound(d),
            ),
          ),
        ),
        Expanded(
          child: Padding(
            padding: insets.copyWith(top: 0),
            child: _content(s, d, view, now),
          ),
        ),
      ],
    );
  }

  Widget _content(Status s, Settings d, HomeView view, DateTime now) {
    final t = context.tokens;
    final bridge = ref.read(uiBridgeProvider);
    final landscape = context.layoutClass == LayoutClass.landscape;
    Widget title() => Semantics(
      header: true,
      liveRegion: true,
      child: Text(
        view.title,
        textAlign: TextAlign.center,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: BlinkType.title.copyWith(color: t.text1),
      ),
    );
    final asleep = !s.breaksEnabled;
    // The arc card takes whatever height is left, so Home never scrolls
    // and never leaves a gap; its contents scale down on short screens.
    final hero = BlinkCard(
      padding: const EdgeInsets.all(14),
      innerGradient: asleep ? mascotStage(context) : null,
      child: SizedBox.expand(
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
                size: 196,
                center: asleep
                    ? Column(
                        children: [
                          const SizedBox(height: 34),
                          const BlinkMascot(
                            pose: MascotPose.asleep,
                            size: 98,
                            semanticLabel: 'Blink is asleep',
                          ),
                          Text(
                            view.caption,
                            style: BlinkType.caption.copyWith(
                              fontSize: 9,
                              color: t.text2,
                            ),
                          ),
                        ],
                      )
                    : null,
              ),
              const SizedBox(height: 4),
              _IntervalRow(settings: d, view: view, enabled: s.breaksEnabled),
            ],
          ),
        ),
      ),
    );
    // A missing permission takes the action's place until it is allowed:
    // one call to action, never a second card.
    final fix = _permissionFix(ref.watch(permissionsProvider).value, d, bridge);
    final action = fix != null && s.breaksEnabled
        ? BlinkActionPill(
            label: fix.$1,
            icon: Icons.arrow_forward,
            onPressed: () async {
              // Say why first, as onboarding does, then open the setting.
              BlinkToast.warning(context, fix.$3, fix.$4);
              await Future<void>.delayed(const Duration(milliseconds: 1200));
              fix.$2();
            },
          )
        : !s.breaksEnabled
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
    final tiles = _Cards(status: s, settings: d, now: now);
    const gap = SizedBox(height: BlinkSpace.gap);

    if (landscape) {
      return Padding(
        padding: const EdgeInsets.only(top: BlinkSpace.gap),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(width: 250, child: hero),
            const SizedBox(width: BlinkSpace.gap),
            // The action on the hero's top line, the tiles on its bottom
            // line; the spare height between them.
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisAlignment: action == null
                    ? MainAxisAlignment.end
                    : MainAxisAlignment.spaceBetween,
                children: [?action, tiles],
              ),
            ),
          ],
        ),
      );
    }
    final card = _card;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // While a reminder card waits it takes the title's place (the arc
        // still shows the status), so the arc keeps its room.
        if (card != null)
          Padding(
            padding: const EdgeInsets.only(top: 8, bottom: BlinkSpace.gap),
            child: PromptCard(kind: card, onAnswer: (a) => _answer(card, a)),
          )
        else
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: title(),
          ),
        Expanded(child: hero),
        if (action != null) ...[gap, action],
        gap,
        tiles,
      ],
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
  const _IntervalRow({
    required this.settings,
    required this.view,
    required this.enabled,
  });

  final Settings settings;
  final HomeView view;

  /// Breaks on, from the live status (the saved setting can lag it).
  final bool enabled;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final resumes = view.resumesAt;
    final disabled = !enabled && resumes == null;
    Widget middle(String top, String value) => Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(top, style: BlinkType.caption.copyWith(color: t.text2)),
        Text(
          value,
          style: BlinkType.label.copyWith(
            fontSize: 15,
            color: t.text1,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
    if (resumes != null || disabled) {
      return SizedBox(
        width: 220,
        height: 40,
        child: Center(
          child: resumes != null
              ? middle('Resumes at', clockTime(resumes))
              : middle('Breaks', 'Off'),
        ),
      );
    }
    final f = settings.breakFrequencySeconds;
    void step(int dir) => ref.editSettings(
      (d) => d.copyWith(
        breakFrequencySeconds: durationStep(d.breakFrequencySeconds, dir),
      ),
    );
    return SizedBox(
      width: 220,
      height: 40,
      child: Row(
        children: [
          BlinkCircleButton(
            icon: Icons.remove,
            label: 'Shorter interval',
            size: 36,
            onPressed: () => step(-1),
          ),
          Expanded(child: middle('Every', durationLabel(f))),
          BlinkCircleButton(
            icon: Icons.add,
            label: 'Longer interval',
            size: 36,
            onPressed: () => step(1),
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
    // No "Today": the card is about today, and 09:00–21:00 must fit.
    return '${hhmm(r.fromMinutes)}–${hhmm(r.toMinutes)}$more';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = settings;
    final bridge = ref.read(uiBridgeProvider);
    final on = status.breaksEnabled;
    final until = status.disabledUntil;
    void go(int tab) => ref.read(shellTabProvider.notifier).go(tab);
    return Row(
      children: [
        Expanded(
          child: BlinkBentoCard(
            icon: Icons.power_settings_new,
            title: 'Breaks',
            subtitle: on
                ? 'Every ${durationLabel(d.breakFrequencySeconds)}'
                : until == null
                ? 'Off'
                : 'Off for ${minutesLabel(until.difference(now))}',
            highlighted: on,
            onTap: () => go(1),
            trailing: BlinkToggle(
              value: on,
              small: true,
              onHighlight: on,
              semanticLabel: 'Breaks',
              onChanged: (v) =>
                  v ? bridge.enableBreaks() : bridge.disableBreaks(null),
            ),
          ),
        ),
        const SizedBox(width: BlinkSpace.gap),
        Expanded(
          child: BlinkBentoCard(
            icon: Icons.schedule,
            title: 'Working hours',
            subtitle: _hours(),
            onTap: () => go(1),
            trailing: BlinkToggle(
              value: d.workingHoursEnabled,
              small: true,
              semanticLabel: 'Working hours',
              onChanged: on
                  ? (v) => ref.editSettings(
                      (s) => s.copyWith(workingHoursEnabled: v),
                    )
                  : null,
            ),
          ),
        ),
      ],
    );
  }
}

/// The permission Home asks for in place of its action, with what opens
/// it and why it is needed; null when nothing the current settings need
/// is missing.
(String, VoidCallback, String, String)? _permissionFix(
  Permissions? p,
  Settings d,
  UiBridge bridge,
) {
  if (p == null) return null;
  // Restricted battery use stops Blink soon after its screen closes: no break would ever come.
  if (p.batteryRestricted) {
    return (
      'Allow battery use',
      bridge.openBatterySettings,
      'Battery is Restricted',
      'Set it to Unrestricted',
    );
  }
  if (d.notificationType == NotificationType.popup && !p.overlay) {
    return (
      'Allow Appear on top',
      bridge.openOverlaySettings,
      'Appear on top needed',
      'It shows breaks over apps',
    );
  }
  if (!p.notifications) {
    return (
      'Turn on notifications',
      bridge.openNotificationSettings,
      'Notifications needed',
      'They say a break is due',
    );
  }
  return null;
}
