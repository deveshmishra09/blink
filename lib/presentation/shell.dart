import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'home/home_screen.dart';
import 'look/look_screen.dart';
import 'schedule/schedule_screen.dart';
import 'settings/settings_screen.dart';
import 'theme.dart';
import 'widgets/blink.dart';

/// The selected tab; Home tiles switch it.
final shellTabProvider = NotifierProvider<ShellTab, int>(ShellTab.new);

final class ShellTab extends Notifier<int> {
  @override
  int build() => 0;

  void go(int index) => state = index;
}

const List<BlinkTab> _tabs = [
  (icon: Icons.grid_view_rounded, label: 'Home'),
  (icon: Icons.calendar_today_outlined, label: 'Schedule'),
  (icon: Icons.brush_outlined, label: 'Look'),
  (icon: Icons.settings_outlined, label: 'Settings'),
];

/// Four peer tabs in the floating bar (v2-final section 3). Each tab keeps
/// its own stack; re-tapping the active tab returns it to the top.
class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key});

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  final _navigators = List.generate(4, (_) => GlobalKey<NavigatorState>());
  final _scrolls = List.generate(4, (_) => ScrollController());

  @override
  void dispose() {
    for (final c in _scrolls) {
      c.dispose();
    }
    super.dispose();
  }

  Widget _root(int i) => switch (i) {
    0 => const HomeScreen(),
    1 => const ScheduleScreen(),
    2 => const LookScreen(),
    _ => const SettingsScreen(),
  };

  void _select(int i) {
    final current = ref.read(shellTabProvider);
    if (i != current) {
      ref.read(shellTabProvider.notifier).go(i);
      return;
    }
    final nav = _navigators[i].currentState;
    if (nav != null && nav.canPop()) {
      nav.popUntil((r) => r.isFirst);
    } else if (_scrolls[i].hasClients) {
      _scrolls[i].animateTo(
        0,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final index = ref.watch(shellTabProvider);
    final t = context.tokens;
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Scaffold(
      body: Stack(
        children: [
          IndexedStack(
            index: index,
            children: [
              for (var i = 0; i < 4; i++)
                NavigatorPopHandler(
                  enabled: i == index,
                  onPopWithResult: (_) => _navigators[i].currentState?.pop(),
                  child: TabScroll(
                    controller: _scrolls[i],
                    child: Navigator(
                      key: _navigators[i],
                      onGenerateRoute: (_) =>
                          MaterialPageRoute<void>(builder: (_) => _root(i)),
                    ),
                  ),
                ),
            ],
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 92 + bottom,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [t.page.withValues(alpha: 0), t.page],
                    stops: const [0, .62],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 20 + bottom,
            child: BlinkTabBar(tabs: _tabs, index: index, onSelect: _select),
          ),
        ],
      ),
    );
  }
}

/// The scroll controller of a tab's root page, for re-tap to top.
class TabScroll extends InheritedWidget {
  const TabScroll({super.key, required this.controller, required super.child});

  final ScrollController controller;

  static ScrollController? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<TabScroll>()?.controller;

  @override
  bool updateShouldNotify(TabScroll old) => old.controller != controller;
}

/// A tab page: optional back circle, the 34 dp light title, then cards
/// 10 apart, with room under them for the tab bar.
class BlinkPage extends StatelessWidget {
  const BlinkPage({
    super.key,
    required this.title,
    required this.children,
    this.back = false,
    this.root = false,
    this.action,
  });

  final String title;
  final List<Widget> children;
  final bool back;

  /// A tab's root page: its list answers re-tap to top.
  final bool root;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            if (back || action != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 6, 12, 0),
                child: Row(
                  children: [
                    if (back)
                      BlinkCircleButton(
                        icon: Icons.arrow_back,
                        label: 'Back',
                        onPressed: () => Navigator.of(context).maybePop(),
                      ),
                    const Spacer(),
                    ?action,
                  ],
                ),
              ),
            Expanded(
              child: ListView(
                controller: root ? TabScroll.of(context) : null,
                padding: EdgeInsets.fromLTRB(
                  14,
                  back || action != null ? 8 : 12,
                  14,
                  120 + MediaQuery.paddingOf(context).bottom,
                ),
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(6, 0, 6, 10),
                    child: Semantics(
                      header: true,
                      child: Text(
                        title,
                        style: BlinkType.pageTitle.copyWith(color: t.text1),
                      ),
                    ),
                  ),
                  for (var i = 0; i < children.length; i++) ...[
                    if (i > 0) const SizedBox(height: 10),
                    children[i],
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Pushes [page] inside the current tab.
Future<void> pushPage(BuildContext context, Widget page) =>
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

/// A small section label between lists ("Phone").
class BlinkSection extends StatelessWidget {
  const BlinkSection(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
    child: Text(
      label,
      style: BlinkType.body.copyWith(fontSize: 13, color: context.tokens.text2),
    ),
  );
}
