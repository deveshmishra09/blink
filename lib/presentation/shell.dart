import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'home/home_screen.dart';
import 'layout.dart';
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
  (icon: Icons.calendar_today, label: 'Schedule'),
  (icon: Icons.brush, label: 'Look'),
  (icon: Icons.settings, label: 'Settings'),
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
  late final _observers = List.generate(
    4,
    (_) => _StackObserver(() {
      if (mounted) setState(() {});
    }),
  );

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
    final pad = MediaQuery.paddingOf(context);
    final layout = context.layoutClass;
    final rail = layout == LayoutClass.landscape;
    // One Back handler for the shell: Back pops the open tab's own stack
    // first, then leaves the app. (A NavigatorPopHandler per tab would run
    // every tab's pop, even the hidden ones.)
    final active = _navigators[index].currentState;
    final stack = IndexedStack(
      index: index,
      children: [
        for (var i = 0; i < 4; i++)
          TabScroll(
            controller: _scrolls[i],
            child: Navigator(
              key: _navigators[i],
              observers: [_observers[i]],
              onGenerateRoute: (_) =>
                  MaterialPageRoute<void>(builder: (_) => _root(i)),
            ),
          ),
      ],
    );
    return PopScope(
      canPop: !(active?.canPop() ?? false),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _navigators[index].currentState?.maybePop();
      },
      child: Scaffold(
        body: rail
            // Landscape (adaptive): the same bar stands as a rail at the
            // left, so the short screen keeps all its height for content.
            ? Row(
                children: [
                  Padding(
                    padding: EdgeInsets.fromLTRB(16 + pad.left, 0, 8, 0),
                    child: Center(
                      child: SizedBox(
                        height:
                            (MediaQuery.sizeOf(context).height -
                                    pad.vertical -
                                    32)
                                .clamp(0.0, 248.0),
                        child: BlinkTabBar(
                          tabs: _tabs,
                          index: index,
                          onSelect: _select,
                          vertical: true,
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: MediaQuery.removePadding(
                      context: context,
                      removeLeft: true,
                      child: stack,
                    ),
                  ),
                ],
              )
            : Stack(
                children: [
                  stack,
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    height: 92 + pad.bottom,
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
                    bottom: 20 + pad.bottom,
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 420),
                        child: BlinkTabBar(
                          tabs: _tabs,
                          index: index,
                          onSelect: _select,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

/// Room a tab page leaves at its foot: clear of the floating bar in
/// portrait, a plain margin beside the rail in landscape.
double tabBarClearance(BuildContext context) =>
    (context.layoutClass == LayoutClass.landscape ? 16 : 120) +
    MediaQuery.paddingOf(context).bottom;

/// Rebuilds the shell when a tab's stack changes, so Back knows whether
/// the open tab has a page to pop.
class _StackObserver extends NavigatorObserver {
  _StackObserver(this.onChange);

  final VoidCallback onChange;

  void _later() =>
      WidgetsBinding.instance.addPostFrameCallback((_) => onChange());

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) => _later();

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) => _later();

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _later();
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
                  tabBarClearance(context),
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
                  if (context.isWide)
                    _TwoColumns(children: children)
                  else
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

/// Cards in two columns on a wide screen (responsive). A section label
/// stays with the card after it; the first half of the cards fills the
/// left column, so reading order runs down one column, then the other.
class _TwoColumns extends StatelessWidget {
  const _TwoColumns({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final groups = <List<Widget>>[];
    for (var i = 0; i < children.length; i++) {
      if (children[i] is BlinkSection && i + 1 < children.length) {
        groups.add([children[i], children[++i]]);
      } else {
        groups.add([children[i]]);
      }
    }
    final half = (groups.length + 1) ~/ 2;
    Widget column(Iterable<List<Widget>> gs) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, g) in gs.indexed) ...[
          if (i > 0) const SizedBox(height: 10),
          for (final (j, w) in g.indexed) ...[
            if (j > 0) const SizedBox(height: 10),
            w,
          ],
        ],
      ],
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: column(groups.take(half))),
        const SizedBox(width: 10),
        Expanded(child: column(groups.skip(half))),
      ],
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
