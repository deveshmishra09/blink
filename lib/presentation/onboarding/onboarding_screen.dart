import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/settings.dart';
import '../providers.dart';
import '../settings/system_tab.dart' show extremeSaverNote;

enum _Step { welcome, notifications, overlay, battery }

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
      };
      if (needed) {
        if (mounted) setState(() => _step = next);
        return;
      }
    }
    await ref.read(appInitializedProvider.notifier).complete();
  }

  @override
  Widget build(BuildContext context) {
    final bridge = ref.read(uiBridgeProvider);
    final (title, body, action, onAction) = switch (_step) {
      _Step.welcome => (
        'Blink runs in the background',
        'The app can be accessed via your notification shade, Quick '
            'Settings tile and app shortcuts.',
        "Understood, let's go!",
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
        'Allow Blink to appear over other apps',
        'Popup breaks are drawn over the app you are using, as on the '
            'desktop.',
        'Open settings',
        bridge.openOverlaySettings,
      ),
      _Step.battery => (
        'Keep Blink running',
        'Allowing unrestricted battery use lets Blink restart itself if '
            'your device stops it.\n\n'
            '${extremeSaverNote(ref.watch(appVersionProvider).value?.manufacturer ?? '')}',
        'Open settings',
        bridge.openBatterySettings,
      ),
    };
    return PopScope(
      canPop: false,
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 12),
                    Text(body, style: Theme.of(context).textTheme.bodyLarge),
                    const SizedBox(height: 24),
                    FilledButton(onPressed: onAction, child: Text(action)),
                    if (_step != _Step.welcome) ...[
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: _advance,
                        child: Text(
                          _step == _Step.notifications ? 'Skip' : 'Next',
                        ),
                      ),
                    ],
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
