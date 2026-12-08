import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../home/prompts.dart' show playUrl;
import '../providers.dart';
import '../shell.dart';
import '../theme.dart';
import '../widgets/blink.dart';
import '../widgets/toast.dart';
import 'developer_screen.dart';
import 'licenses_screen.dart';

const String sourceUrl = 'https://github.com/deveshmishra09/blink';
const String upstreamUrl = 'https://github.com/tom-james-watson/breaktimer-app';

/// Placeholder until the policy page is hosted; Play needs the same URL
/// in the store listing.
const String privacyUrl = 'https://example.com/blink/privacy';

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
    final t = context.tokens;
    final bridge = ref.read(uiBridgeProvider);
    Widget line(String text) => Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Text(
        text,
        style: BlinkType.caption.copyWith(height: 1.5, color: t.text2),
      ),
    );
    return BlinkPage(
      title: 'About Blink',
      back: true,
      children: [
        BlinkCard(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                version == null
                    ? 'Build: ...'
                    : 'Build: ${version.versionName} (${version.versionCode})',
                style: BlinkType.label.copyWith(color: t.text1),
              ),
              line('Source: $sourceUrl'),
              line('Licence: GNU General Public License v3.0 or later'),
              line(
                'Based on BreakTimer by Tom Watson, GPL-3.0-or-later '
                '($upstreamUrl).',
              ),
              line(
                'Urbanist typeface by the Urbanist Project Authors, SIL '
                'Open Font License 1.1.',
              ),
              line('Mascot by ktnr.23 on Dribbble.'),
              line(
                'Sounds by pietix, soynoviembre and vadim_makes_sound on '
                'Pixabay, and from BreakTimer.',
              ),
            ],
          ),
        ),
        BlinkList(
          children: [
            BlinkListRow(
              icon: Icons.person_outline_rounded,
              title: 'Developer',
              subtitle: 'Who made Blink',
              onTap: () => pushPage(context, const DeveloperScreen()),
            ),
            BlinkListRow(
              icon: Icons.star_outline_rounded,
              title: 'Rate Blink',
              subtitle: 'On Google Play',
              trailing: Icon(
                Icons.north_east_rounded,
                size: 18,
                color: t.text2,
              ),
              onTap: () async {
                final ok = await bridge.openUrl(playUrl);
                if (!ok && context.mounted) {
                  BlinkToast.error(
                    context,
                    'Can’t open the link',
                    'No app here opens it',
                  );
                }
              },
            ),
            BlinkListRow(
              icon: Icons.privacy_tip_outlined,
              title: 'Privacy policy',
              subtitle: 'Blink collects nothing',
              trailing: Icon(
                Icons.north_east_rounded,
                size: 18,
                color: t.text2,
              ),
              onTap: () async {
                final ok = await bridge.openUrl(privacyUrl);
                if (!ok && context.mounted) {
                  BlinkToast.error(
                    context,
                    'Can’t open the link',
                    'No app here opens it',
                  );
                }
              },
            ),
          ],
        ),
        BlinkList(
          children: [
            BlinkListRow(
              icon: Icons.download_outlined,
              title: 'Import settings',
              onTap: () => _run(context, () async {
                final done = await bridge.importSettings();
                if (done) ref.invalidate(savedSettingsProvider);
                return done ? 'Settings imported' : null;
              }, failure: 'Could not import that file'),
            ),
            BlinkListRow(
              icon: Icons.upload_outlined,
              title: 'Export settings',
              onTap: () => _run(
                context,
                () async =>
                    await bridge.exportSettings() ? 'Settings exported' : null,
                failure: 'Could not export settings',
              ),
            ),
            BlinkListRow(
              icon: Icons.share_outlined,
              title: 'Share logs',
              onTap: bridge.shareLogs,
            ),
            BlinkListRow(
              icon: Icons.description_outlined,
              title: 'Open source licences',
              onTap: () => pushPage(context, const LicensesScreen()),
            ),
          ],
        ),
      ],
    );
  }
}
