import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/settings.dart';
import '../providers.dart';
import '../settings/battery_notes.dart';
import '../theme.dart';
import '../widgets/blink.dart';

enum _Step { welcome, notifications, overlay, battery, ready }

/// Welcome and permission steps (PRD FR-UI-1, FR-UI-2). Back does not
/// leave; every permission step can be skipped.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  _Step _step = _Step.welcome;

  /// The next step still needed, re-checked from current permissions.
  Future<void> _advance() async {
    final p = await ref.read(permissionsProvider.notifier).refreshed();
    final settings = await ref.read(savedSettingsProvider.future);
    final order = _Step.values.skipWhile((s) => s.index <= _step.index);
    for (final next in order) {
      final needed = switch (next) {
        _Step.welcome => false,
        _Step.notifications => p.notificationsRequired && !p.notifications,
        _Step.overlay =>
          settings.notificationType == NotificationType.popup && !p.overlay,
        _Step.battery => !p.batteryExempt,
        _Step.ready => true,
      };
      if (needed) {
        if (mounted) setState(() => _step = next);
        return;
      }
    }
    await _finish();
  }

  Future<void> _finish() =>
      ref.read(appInitializedProvider.notifier).complete();

  @override
  Widget build(BuildContext context) {
    final bridge = ref.read(uiBridgeProvider);
    final t = context.tokens;
    final saver = extremeSaverNote(
      ref.watch(appVersionProvider).value?.manufacturer ?? '',
    );
    final (title, body, action, onAction) = switch (_step) {
      _Step.welcome => (
        'Breaks that fit your day',
        'Blink runs in the background and reminds you to rest your eyes and '
            'stretch. Reach it from your notification shade, Quick Settings '
            'tile and app shortcuts.',
        'Get started',
        _advance,
      ),
      _Step.notifications => (
        'Allow notifications',
        'Blink shows the time to your next break in a notification and '
            'can remind you with one.',
        'Allow',
        () async {
          await bridge.requestNotifications();
          await _advance();
        },
      ),
      _Step.overlay => (
        'Appear over other apps',
        'Popup breaks are drawn over the app you are using, as on the '
            'desktop.',
        'Open settings',
        bridge.openOverlaySettings,
      ),
      _Step.battery => (
        'Keep Blink running',
        'Allowing unrestricted battery use lets Blink restart itself if '
            'your device stops it.',
        'Open settings',
        bridge.openBatterySettings,
      ),
      _Step.ready => ('You are set', saver, 'Start using Blink', _finish),
    };
    final icon = switch (_step) {
      _Step.welcome => null,
      _Step.notifications => Icons.notifications_none,
      _Step.overlay => Icons.layers_outlined,
      _Step.battery => Icons.battery_full,
      _Step.ready => Icons.visibility_outlined,
    };
    final quiet = switch (_step) {
      _Step.welcome || _Step.ready => null,
      _Step.notifications => 'Skip',
      _ => 'Next',
    };
    return PopScope(
      canPop: false,
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          color: t.tile,
                          borderRadius: BorderRadius.circular(34),
                        ),
                        alignment: Alignment.center,
                        child: icon == null
                            ? const BlinkArc(
                                fraction: 34 / 55,
                                value: '28:00',
                                caption: 'until your next break',
                                size: 230,
                              )
                            : Container(
                                width: 150,
                                height: 150,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: _step == _Step.ready
                                      ? t.highlight
                                      : t.raised,
                                ),
                                child: Icon(
                                  icon,
                                  size: 64,
                                  color: _step == _Step.ready
                                      ? t.onHighlight
                                      : t.text1,
                                ),
                              ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(8, 22, 8, 18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Semantics(
                            header: true,
                            child: Text(
                              title,
                              style: BlinkType.pageTitle.copyWith(
                                fontSize: 32,
                                color: t.text1,
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            body,
                            style: BlinkType.body.copyWith(
                              height: 1.5,
                              color: t.text2,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(8, 0, 8, 14),
                      child: Row(
                        children: [
                          for (final s in _Step.values) ...[
                            if (s.index > 0) const SizedBox(width: 5),
                            Expanded(
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                height: 4,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(4),
                                  color: s.index <= _step.index
                                      ? t.solid
                                      : t.lineStrong,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    BlinkActionPill(
                      label: action,
                      icon: Icons.arrow_forward,
                      onPressed: onAction,
                    ),
                    if (quiet != null)
                      TextButton(
                        onPressed: _advance,
                        style: TextButton.styleFrom(
                          foregroundColor: t.text2,
                          minimumSize: const Size.fromHeight(48),
                        ),
                        child: Text(quiet),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
