import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../about/about_screen.dart';
import '../providers.dart';
import '../settings/settings_screen.dart';

/// Home: the full tray menu (PRD FR-UI-10).
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  Future<void> _disable(BuildContext context, WidgetRef ref) async {
    final bridge = ref.read(uiBridgeProvider);
    final choice = await showModalBottomSheet<int>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (label, value) in const [
              ('Indefinitely', -1),
              ('30 minutes', 30),
              ('1 hour', 60),
              ('2 hours', 120),
              ('4 hours', 240),
              ('Rest of day', 0),
            ])
              ListTile(
                title: Text(label),
                onTap: () => Navigator.of(context).pop(value),
              ),
          ],
        ),
      ),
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

  Future<void> _quit(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Quit Blink?'),
        content: const Text(
          'Breaks stop until you open Blink again or restart your device.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Quit'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await ref.read(uiBridgeProvider).quit();
    await SystemNavigator.pop();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(statusProvider);
    final bridge = ref.read(uiBridgeProvider);
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Blink'),
        actions: [
          PopupMenuButton<String>(
            onSelected: (v) => switch (v) {
              'settings' => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
              ),
              'about' => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const AboutScreen()),
              ),
              _ => _quit(context, ref),
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'settings', child: Text('Settings')),
              PopupMenuItem(value: 'about', child: Text('About')),
              PopupMenuItem(value: 'quit', child: Text('Quit')),
            ],
          ),
        ],
      ),
      body: status.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Blink is not running: $e')),
        data: (s) => ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Text(s.headline, style: text.headlineSmall),
            for (final line in s.lines.skip(1)) ...[
              const SizedBox(height: 4),
              Text(line, style: text.bodyLarge),
            ],
            if (s.havingBreak) ...[
              const SizedBox(height: 4),
              Text('Break in progress', style: text.bodyLarge),
            ],
            const SizedBox(height: 32),
            if (s.canStartBreakNow)
              FilledButton.icon(
                onPressed: bridge.startBreakNow,
                icon: const Icon(Icons.self_improvement),
                label: const Text('Start break now'),
              ),
            const SizedBox(height: 12),
            if (s.breaksEnabled)
              OutlinedButton(
                onPressed: () => _disable(context, ref),
                child: const Text('Disable...'),
              )
            else
              FilledButton.tonal(
                onPressed: bridge.enableBreaks,
                child: const Text('Enable'),
              ),
          ],
        ),
      ),
    );
  }
}
