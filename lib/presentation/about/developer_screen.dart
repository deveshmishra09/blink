import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../layout.dart';
import '../providers.dart';
import '../shell.dart';
import '../theme.dart';
import '../widgets/blink.dart';
import '../widgets/toast.dart';

/// One of the developer's links: a plain icon (no brand marks), a name,
/// the handle shown, and where it goes.
typedef DeveloperLink = ({
  IconData icon,
  String name,
  String handle,
  String url,
});

/// Who made Blink, for attribution. Change these to credit whoever
/// publishes the app.
const String developerName = 'devzshx';
const String developerRole = 'Designed and built Blink';

/// The GitHub profile picture, bundled (Blink has no network access).
const String developerAvatar = 'assets/developer/avatar.jpg';

const List<DeveloperLink> developerLinks = [
  (
    icon: Icons.event_rounded,
    name: 'Book a call',
    handle: '15 min on cal.com',
    url: 'https://cal.com/devzshx/15min',
  ),
  (
    icon: Icons.language_rounded,
    name: 'Portfolio',
    handle: 'enterprise-ui-playground.pages.dev',
    url: 'https://enterprise-ui-playground.pages.dev',
  ),
  (
    icon: Icons.code_rounded,
    name: 'GitHub',
    handle: 'deveshmishra09',
    url: 'https://github.com/deveshmishra09',
  ),
  (
    icon: Icons.palette_outlined,
    name: 'Behance',
    handle: 'devzshx',
    url: 'https://www.behance.net/devzshx',
  ),
  (
    icon: Icons.work_outline_rounded,
    name: 'LinkedIn',
    handle: 'in/devzshx',
    url: 'https://www.linkedin.com/in/devzshx/',
  ),
  (
    icon: Icons.smart_display_outlined,
    name: 'YouTube',
    handle: '@devzshx',
    url: 'https://www.youtube.com/@devzshx',
  ),
  (
    icon: Icons.photo_camera_outlined,
    name: 'Instagram',
    handle: '@devzshx',
    url: 'https://www.instagram.com/devzshx',
  ),
  (
    icon: Icons.forum_outlined,
    name: 'Reddit',
    handle: 'u/devzshx',
    url: 'https://www.reddit.com/user/devzshx',
  ),
];

/// About › Developer (design A): a profile card, then the links as rows
/// that open outside Blink. Landscape puts the profile beside the links,
/// which run in two columns where there is room.
class DeveloperScreen extends ConsumerWidget {
  const DeveloperScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final bridge = ref.read(uiBridgeProvider);
    Future<void> open(String url) async {
      final ok = await bridge.openUrl(url);
      if (!ok && context.mounted) {
        BlinkToast.error(
          context,
          'Can’t open the link',
          'No app here opens it',
        );
      }
    }

    Widget row(DeveloperLink l) => BlinkListRow(
      leading: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(color: t.muted, shape: BoxShape.circle),
        child: Icon(l.icon, size: 18, color: t.text1),
      ),
      title: l.name,
      subtitle: l.handle,
      trailing: Icon(Icons.north_east_rounded, size: 18, color: t.text2),
      onTap: () => open(l.url),
    );

    final landscape = context.layoutClass != LayoutClass.compact;
    final avatar = landscape ? 76.0 : 84.0;
    final profile = BlinkCard(
      padding: EdgeInsets.fromLTRB(
        16,
        landscape ? 16 : 22,
        16,
        landscape ? 16 : 20,
      ),
      child: Column(
        mainAxisSize: landscape ? MainAxisSize.max : MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          ExcludeSemantics(
            child: Container(
              width: avatar,
              height: avatar,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: t.border, width: context.hairline),
                image: const DecorationImage(
                  image: AssetImage(developerAvatar),
                  fit: BoxFit.cover,
                ),
              ),
            ),
          ),
          SizedBox(height: landscape ? 14 : 10),
          Semantics(
            header: true,
            child: Text(
              developerName,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: BlinkType.pageTitle.copyWith(fontSize: 24, color: t.text1),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            developerRole,
            textAlign: TextAlign.center,
            maxLines: 2,
            style: BlinkType.sub.copyWith(color: t.text2),
          ),
        ],
      ),
    );

    if (landscape) {
      // The profile stays put, as tall as the rail and level with it; only
      // the links scroll.
      return BlinkPage(
        title: 'Developer',
        back: true,
        body: LayoutBuilder(
          builder: (context, c) {
            final side = (c.maxWidth * .3).clamp(200.0, 280.0);
            final rest = c.maxWidth - side - BlinkSpace.gap;
            // Two columns of links once each can be 260 wide.
            final columns = rest >= 2 * 260 + BlinkSpace.gap ? 2 : 1;
            final per = (developerLinks.length / columns).ceil();
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: side,
                  height: railExtent.clamp(
                    0,
                    c.maxHeight - tabBarFoot(context),
                  ),
                  child: profile,
                ),
                const SizedBox(width: BlinkSpace.gap),
                Expanded(
                  child: ListView(
                    padding: EdgeInsets.only(bottom: tabBarFoot(context)),
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (var i = 0; i < columns; i++) ...[
                            if (i > 0) const SizedBox(width: BlinkSpace.gap),
                            Expanded(
                              child: BlinkList(
                                children: [
                                  for (final l
                                      in developerLinks.skip(i * per).take(per))
                                    row(l),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
        children: const [],
      );
    }

    return BlinkPage(
      title: 'Developer',
      back: true,
      children: [
        profile,
        BlinkList(children: [for (final l in developerLinks) row(l)]),
      ],
    );
  }
}
