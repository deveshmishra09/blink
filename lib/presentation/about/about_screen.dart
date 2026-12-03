import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../providers.dart';

const String sourceUrl = 'https://github.com/deveshmishra09/blink';
const String upstreamUrl = 'https://github.com/tom-james-watson/breaktimer-app';

/// About (PRD FR-UI-13), with Share logs and import or export (FR-SET-9).
class AboutScreen extends ConsumerWidget {
  const AboutScreen({super.key});

  /// Runs [action] and reports its message, or [failure] if it throws.
  static Future<void> _run(
    BuildContext context,
    Future<String?> Function() action, {
    required String failure,
  }) async {
    final messenger = ScaffoldMessenger.of(context);
    String? message;
    try {
      message = await action();
    } on Exception catch (e) {
      message = '$failure: $e';
    }
    if (message != null) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final version = ref.watch(appVersionProvider).value;
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('About')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text('Blink', style: text.headlineMedium),
          const SizedBox(height: 4),
          Text(
            version == null
                ? 'Build: ...'
                : 'Build: ${version.versionName} (${version.versionCode})',
          ),
          const SizedBox(height: 24),
          const Text('Source: $sourceUrl'),
          const SizedBox(height: 8),
          const Text('Licence: GNU General Public License v3.0 or later'),
          const SizedBox(height: 8),
          const Text(
            'Based on BreakTimer by Tom Watson, GPL-3.0-or-later '
            '($upstreamUrl).',
          ),
          const SizedBox(height: 8),
          const Text(
            'Geist typeface by the Geist Project Authors, SIL Open '
            'Font License 1.1.',
          ),
          const SizedBox(height: 24),
          OutlinedButton(
            onPressed: () => _run(context, () async {
              final done = await ref.read(uiBridgeProvider).importSettings();
              if (done) ref.invalidate(savedSettingsProvider);
              return done ? 'Settings imported' : null;
            }, failure: 'Could not import that file'),
            child: const Text('Import settings'),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: () => _run(
              context,
              () async => await ref.read(uiBridgeProvider).exportSettings()
                  ? 'Settings exported'
                  : null,
              failure: 'Could not export settings',
            ),
            child: const Text('Export settings'),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: ref.read(uiBridgeProvider).shareLogs,
            child: const Text('Share logs'),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: () => showLicensePage(
              context: context,
              applicationName: 'Blink',
              applicationVersion: version?.versionName,
            ),
            child: const Text('Open source licences'),
          ),
        ],
      ),
    );
  }
}
