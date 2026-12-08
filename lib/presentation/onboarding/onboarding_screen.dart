import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/settings.dart';
import '../../vendor/liquid_glass/liquid_glass_screen.dart';
import '../edit.dart';
import '../layout.dart';
import '../providers.dart';
import '../settings/battery_notes.dart';
import '../theme.dart';
import '../widgets/blink.dart';
import '../widgets/mascot.dart';
import '../widgets/toast.dart';
import 'astro_art.dart';
import 'rhythm_step.dart';

enum _Step { welcome, rhythm, permissions, ready }

/// Welcome, then three steps under a thin stepper: the break rhythm (with
/// a sample hour), permissions and ready (PRD FR-UI-1, FR-UI-2). Back does
/// not leave; the permissions step can be skipped, and is left out when
/// nothing is missing.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  _Step _step = _Step.welcome;

  /// Taps on Continue while a needed permission is missing; the first one
  /// brings in Not now, each one shakes the button again.
  int _denials = 0;

  /// Notifications (where Android asks) and Appear on top (popup breaks)
  /// are needed for breaks to show at all; the battery one only helps.
  bool _essentialsOk() {
    final p = ref.read(permissionsProvider).value;
    final d = ref.read(savedSettingsProvider).value;
    if (p == null) return false;
    final notifications = !p.notificationsRequired || p.notifications;
    final overlay =
        (d?.notificationType ?? NotificationType.popup) !=
            NotificationType.popup ||
        p.overlay;
    // Restricted battery use would stop Blink in the background: it blocks too.
    return notifications && overlay && !p.batteryRestricted;
  }

  /// The next step still needed, re-checked from current permissions.
  Future<void> _advance() async {
    if (_step == _Step.welcome) {
      setState(() => _step = _Step.rhythm);
      return;
    }
    if (_step == _Step.rhythm) {
      final p = await ref.read(permissionsProvider.notifier).refreshed();
      final settings = await ref.read(savedSettingsProvider.future);
      final missing =
          (p.notificationsRequired && !p.notifications) ||
          (settings.notificationType == NotificationType.popup && !p.overlay) ||
          !p.batteryExempt;
      if (mounted) {
        setState(() => _step = missing ? _Step.permissions : _Step.ready);
      }
      return;
    }
    if (_step == _Step.permissions) {
      await ref.read(permissionsProvider.notifier).refresh();
      if (!mounted) return;
      if (!_essentialsOk()) {
        unawaited(HapticFeedback.heavyImpact());
        setState(() => _denials++);
        BlinkToast.warning(
          context,
          'Permissions needed',
          'Allow the ones in red',
        );
        return;
      }
      setState(() => _step = _Step.ready);
      return;
    }
    await _finish();
  }

  Future<void> _finish() =>
      ref.read(appInitializedProvider.notifier).complete();

  @override
  Widget build(BuildContext context) {
    // The welcome is the liquid-glass night sky where the lens can be
    // drawn (Impeller); elsewhere, and in tests, the mascot page below.
    if (_step == _Step.welcome && ui.ImageFilter.isShaderFilterSupported) {
      return PopScope(
        canPop: false,
        child: Material(
          type: MaterialType.transparency,
          child: DefaultTextStyle(
            style: const TextStyle(fontFamily: 'Urbanist'),
            child: LiquidGlassScreen(
              theme: blinkNight,
              onPrimaryPress: _advance,
            ),
          ),
        ),
      );
    }
    final t = context.tokens;
    final d = ref.watch(savedSettingsProvider).value;
    final landscape = context.layoutClass == LayoutClass.landscape;
    final first = d == null
        ? ''
        : 'Your first break comes after '
              '${durationLabel(d.breakFrequencySeconds)} on your phone. ';
    final (title, body, action, quiet) = switch (_step) {
      _Step.welcome => (
        'Meet Blink',
        'Blink reminds you to rest your eyes and stretch, then gets out of '
            'the way.',
        'Get started',
        null,
      ),
      _Step.rhythm => (
        'Your break rhythm',
        'Blink counts only while you use your phone.\nTry a sample hour.',
        'Continue',
        null,
      ),
      _Step.permissions => (
        'A few permissions',
        'Each keeps breaks on time. Change them later in Settings.',
        'Continue',
        'Not now',
      ),
      _Step.ready => (
        'You are set',
        '${first}Locked time never counts.',
        'Start using Blink',
        null,
      ),
    };
    ref.watch(permissionsProvider);
    final permissions = _step == _Step.permissions;
    final blocked = permissions && !_essentialsOk();
    final hero = permissions
        ? _PermissionsCard(focus: blocked && _denials > 0)
        : BlinkCard(
            innerGradient: mascotStage(context),
            padding: const EdgeInsets.all(14),
            child: SizedBox.expand(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    BlinkMascot(
                      size: landscape ? 140 : 170,
                      semanticLabel: 'Blink, the mascot, blinking',
                    ),
                  ],
                ),
              ),
            ),
          );
    final copy = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: EdgeInsets.only(top: landscape ? 0 : 20, bottom: 8),
          child: Semantics(
            header: true,
            child: Text(
              title,
              style: BlinkType.pageTitle.copyWith(color: t.text1),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Text(body, style: BlinkType.body.copyWith(color: t.text2)),
        ),
      ],
    );
    final rhythm = _step == _Step.rhythm;
    final steps = _step == _Step.welcome
        ? null
        : OnboardingSteps(step: _step.index - 1);
    final still = MediaQuery.disableAnimationsOf(context);
    // Not now waits until Continue has been refused once, so nobody skips
    // the permissions without seeing why they matter.
    final showQuiet = quiet != null && (!permissions || _denials > 0);
    final actions = <Widget>[
      TweenAnimationBuilder<double>(
        key: ValueKey(_denials),
        tween: Tween(begin: _denials == 0 || still ? 1 : 0, end: 1),
        duration: const Duration(milliseconds: 460),
        builder: (context, v, child) => Transform.translate(
          offset: Offset(math.sin(v * math.pi * 6) * 10 * (1 - v), 0),
          child: child,
        ),
        child: BlinkActionPill(
          label: action,
          icon: Icons.arrow_forward,
          blocked: blocked,
          neutral: true,
          onPressed: _advance,
        ),
      ),
      AnimatedSize(
        duration: still ? Duration.zero : const Duration(milliseconds: 320),
        curve: const Cubic(0.23, 1, 0.32, 1),
        child: !showQuiet
            ? const SizedBox(width: double.infinity)
            : TweenAnimationBuilder<double>(
                tween: Tween(begin: still ? 1 : 0, end: 1),
                duration: const Duration(milliseconds: 320),
                curve: const Cubic(0.23, 1, 0.32, 1),
                builder: (context, v, child) => Opacity(
                  opacity: v,
                  child: Transform.translate(
                    offset: Offset(0, (1 - v) * 8),
                    child: child,
                  ),
                ),
                child: BlinkPressable(
                  onTap: () => setState(() => _step = _Step.ready),
                  semanticLabel: quiet,
                  child: SizedBox(
                    height: 44,
                    width: double.infinity,
                    child: Center(
                      child: Text(
                        quiet,
                        style: BlinkType.label.copyWith(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
                          color: t.text2,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
      ),
    ];
    final pad = MediaQuery.paddingOf(context);
    return PopScope(
      canPop: false,
      child: Scaffold(
        body: Padding(
          padding: EdgeInsets.fromLTRB(
            (landscape ? BlinkSpace.edgeLandscape : BlinkSpace.edge) +
                (landscape ? pad.left : 0),
            pad.top + 8,
            (landscape ? BlinkSpace.edgeLandscape : BlinkSpace.edge) +
                pad.right,
            BlinkSpace.edge + pad.bottom,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: landscape ? 900 : 480),
              child: landscape
                  // Landscape: the picture (or the sample hour) on the
                  // left; on the right the stepper on top, the words and
                  // the action on the bottom line, level with the picture.
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SizedBox(
                          width: rhythm ? 330 : 300,
                          child: rhythm
                              ? const RhythmSampleCard(expand: true)
                              : hero,
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              ?steps,
                              if (rhythm) ...[
                                // The stepper names the step; the controls
                                // take the height left and scroll.
                                const Expanded(
                                  child: SingleChildScrollView(
                                    child: RhythmControls(dense: true),
                                  ),
                                ),
                                const SizedBox(height: 12),
                              ] else ...[
                                const Spacer(),
                                Flexible(
                                  flex: 100,
                                  child: SingleChildScrollView(child: copy),
                                ),
                              ],
                              ...actions,
                            ],
                          ),
                        ),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ?steps,
                        if (rhythm)
                          Expanded(
                            child: SingleChildScrollView(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 4),
                                    child: Semantics(
                                      header: true,
                                      child: Text(
                                        title,
                                        style: BlinkType.pageTitle.copyWith(
                                          color: t.text1,
                                        ),
                                      ),
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 12),
                                    child: Text(
                                      body,
                                      style: BlinkType.body.copyWith(
                                        color: t.text2,
                                      ),
                                    ),
                                  ),
                                  const RhythmSampleCard(),
                                  const SizedBox(height: BlinkSpace.gap),
                                  const RhythmControls(),
                                  const SizedBox(height: BlinkSpace.gap),
                                ],
                              ),
                            ),
                          )
                        else ...[
                          Expanded(child: hero),
                          copy,
                        ],
                        ...actions,
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The permissions step's picture: one row per permission, each with its
/// state (a tick when allowed) or the action that grants it.
class _PermissionsCard extends ConsumerWidget {
  const _PermissionsCard({this.focus = false});

  /// After a refused Continue: the missing needed rows turn red and the
  /// rest step back, like a guided walkthrough.
  final bool focus;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(permissionsProvider).value;
    final d = ref.watch(savedSettingsProvider).value;
    final bridge = ref.read(uiBridgeProvider);
    final t = context.tokens;
    final saver = extremeSaverNote(
      ref.watch(appVersionProvider).value?.manufacturer ?? '',
    );
    Widget state(bool granted, VoidCallback fix, String label) => granted
        ? Semantics(
            label: '$label allowed',
            child: Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(color: t.solid, shape: BoxShape.circle),
              child: Icon(Icons.check, size: 16, color: t.onSolid),
            ),
          )
        : BlinkCircleButton(
            icon: Icons.arrow_forward,
            label: 'Allow $label',
            style: BlinkCircleStyle.solid,
            size: 32,
            onPressed: fix,
          );
    final still = MediaQuery.disableAnimationsOf(context);
    // One row: in red while focused and missing; dimmed while focused on
    // the others.
    Widget row({
      required bool needed,
      required bool granted,
      required Widget child,
    }) {
      final red = focus && needed && !granted;
      final back = focus && !red;
      return AnimatedOpacity(
        duration: still ? Duration.zero : const Duration(milliseconds: 240),
        opacity: back ? .4 : 1,
        child: AnimatedContainer(
          duration: still ? Duration.zero : const Duration(milliseconds: 240),
          curve: const Cubic(0.23, 1, 0.32, 1),
          padding: EdgeInsets.symmetric(horizontal: red ? 10 : 0),
          decoration: BoxDecoration(
            color: red
                ? BlinkToast.danger.withValues(alpha: .08)
                : const Color(0x00000000),
            borderRadius: BorderRadius.circular(BlinkRadii.mid),
            border: Border.all(
              color: red
                  ? BlinkToast.danger.withValues(alpha: .7)
                  : const Color(0x00000000),
              width: 1.5,
            ),
          ),
          child: child,
        ),
      );
    }

    final notifications = p?.notifications ?? false;
    final overlay = p?.overlay ?? false;
    final rows = <Widget>[
      if (p == null || p.notificationsRequired)
        row(
          needed: true,
          granted: notifications,
          child: BlinkListRow(
            icon: Icons.notifications,
            title: 'Notifications',
            subtitle: notifications
                ? 'Allowed'
                : focus
                ? 'Needed for break alerts'
                : 'Time to break',
            trailing: state(notifications, () async {
              await bridge.requestNotifications();
              await ref.read(permissionsProvider.notifier).refresh();
            }, 'Notifications'),
          ),
        ),
      if (d == null || d.notificationType == NotificationType.popup)
        row(
          needed: true,
          granted: overlay,
          child: BlinkListRow(
            icon: Icons.layers,
            title: 'Appear on top',
            subtitle: overlay
                ? 'Allowed'
                : focus
                ? 'Needed to show breaks'
                : 'For popup breaks',
            trailing: state(
              overlay,
              bridge.openOverlaySettings,
              'Appear on top',
            ),
          ),
        ),
      row(
        needed: p?.batteryRestricted ?? false,
        granted: p?.batteryExempt ?? false,
        child: BlinkListRow(
          icon: Icons.battery_full,
          title: 'Unrestricted battery',
          subtitle: (p?.batteryRestricted ?? false)
              ? 'Restricted: breaks can’t run'
              : 'Recommended: lets Blink restart',
          trailing: state(
            p?.batteryExempt ?? false,
            bridge.openBatterySettings,
            'Unrestricted battery',
          ),
        ),
      ),
    ];
    return BlinkCard(
      child: LayoutBuilder(
        builder: (context, c) => SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: c.maxHeight),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < rows.length; i++) ...[
                  if (i > 0) Divider(height: 1, thickness: 1, color: t.divider),
                  rows[i],
                ],
                Padding(
                  padding: const EdgeInsets.only(top: 4, bottom: 10),
                  child: Text(
                    saver,
                    style: BlinkType.sub.copyWith(color: t.text3),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
