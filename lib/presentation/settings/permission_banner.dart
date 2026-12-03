import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/settings.dart';
import '../providers.dart';

/// Non-modal banner for missing permissions (PRD FR-UI-4).
class PermissionBanner extends ConsumerWidget {
  const PermissionBanner({required this.draft, super.key});

  final Settings draft;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(permissionsProvider).value;
    if (p == null) return const SizedBox.shrink();
    final bridge = ref.read(uiBridgeProvider);
    final popup = draft.notificationType == NotificationType.popup;
    return Column(
      children: [
        if (popup && !p.overlay)
          MaterialBanner(
            content: const Text(
              'Popup breaks need permission to appear over other apps.',
            ),
            actions: [
              TextButton(
                onPressed: bridge.openOverlaySettings,
                child: const Text('Fix'),
              ),
            ],
          ),
        if (!p.notifications)
          MaterialBanner(
            content: const Text(
              'Notifications are off, so the status line and notification '
              'breaks are hidden.',
            ),
            actions: [
              TextButton(
                onPressed: bridge.openNotificationSettings,
                child: const Text('Fix'),
              ),
            ],
          ),
      ],
    );
  }
}
