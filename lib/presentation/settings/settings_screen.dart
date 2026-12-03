import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/settings.dart';
import '../providers.dart';
import 'customization_tab.dart';
import 'general_tab.dart';
import 'permission_banner.dart';
import 'system_tab.dart';
import 'working_hours_tab.dart';

typedef SettingsEdit = ValueChanged<Settings>;

/// Settings with a local draft and Save (PRD FR-UI-5, FR-UI-6).
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  Settings? _draft;
  bool _saving = false;

  Future<void> _save(Settings draft) async {
    setState(() => _saving = true);
    try {
      await ref.read(savedSettingsProvider.notifier).save(draft);
      if (!mounted) return;
      setState(() => _draft = ref.read(savedSettingsProvider).value);
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Settings saved')));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final saved = ref.watch(savedSettingsProvider);
    return saved.when(
      loading: () =>
          const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, _) => Scaffold(
        appBar: AppBar(title: const Text('Settings')),
        body: Center(child: Text('Could not load settings: $e')),
      ),
      data: (settings) {
        final draft = _draft ??= settings;
        final dirty = draft != settings;
        void edit(Settings next) => setState(() => _draft = next);
        final wide = MediaQuery.sizeOf(context).width >= 600;
        return DefaultTabController(
          length: 4,
          child: Scaffold(
            appBar: AppBar(
              title: const Text('Settings'),
              actions: [
                if (dirty)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilledButton(
                      onPressed: _saving ? null : () => _save(draft),
                      child: const Text('Save'),
                    ),
                  ),
              ],
              bottom: TabBar(
                isScrollable: !wide,
                tabAlignment: wide ? TabAlignment.fill : TabAlignment.start,
                tabs: const [
                  Tab(text: 'General'),
                  Tab(text: 'Working Hours'),
                  Tab(text: 'Customization'),
                  Tab(text: 'System'),
                ],
              ),
            ),
            body: Column(
              children: [
                PermissionBanner(draft: draft),
                Expanded(
                  child: TabBarView(
                    children: [
                      GeneralTab(draft: draft, onChanged: edit),
                      WorkingHoursTab(draft: draft, onChanged: edit),
                      CustomizationTab(draft: draft, onChanged: edit),
                      SystemTab(draft: draft, onChanged: edit),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Scrolling column of cards used by every tab.
class SettingsTabBody extends StatelessWidget {
  const SettingsTabBody({required this.children, super.key});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => ListView.separated(
    padding: const EdgeInsets.all(16),
    itemCount: children.length,
    separatorBuilder: (_, _) => const SizedBox(height: 16),
    itemBuilder: (_, i) => Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: children[i],
      ),
    ),
  );
}
