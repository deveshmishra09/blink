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
    final mq = MediaQuery.of(context);
    final pad = mq.padding;
    final rail = context.layoutClass == LayoutClass.landscape;
    // The keyboard covers the bar's place: the bar steps aside rather
    // than riding up over the fields.
    final keyboard = mq.viewInsets.bottom > 0;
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
    final bar = BlinkTabBar(
      tabs: _tabs,
      index: index,
      onSelect: _select,
      vertical: rail,
    );
    return PopScope(
      canPop: !(active?.canPop() ?? false),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _navigators[index].currentState?.maybePop();
      },
      child: Scaffold(
        body: Stack(
          children: [
            stack,
            if (rail)
              // Landscape: the bar stands at the right edge, its top in
              // line with the first content under the top bar, never so
              // low that it leaves the screen.
              Positioned(
                right: 10 + pad.right,
                top: railTop(context),
                child: IgnorePointer(
                  ignoring: keyboard,
                  child: AnimatedOpacity(
                    opacity: keyboard ? 0 : 1,
                    duration: const Duration(milliseconds: 120),
                    child: bar,
                  ),
                ),
              )
            else
              Positioned(
                left: 0,
                right: 0,
                // Close to the foot: just clear of the gesture bar (or 8 px
                // above the edge with buttons).
                bottom: tabBarFoot(context),
                child: IgnorePointer(
                  ignoring: keyboard,
                  child: AnimatedOpacity(
                    opacity: keyboard ? 0 : 1,
                    duration: const Duration(milliseconds: 120),
                    child: Center(child: bar),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Height of the tab bar (46 px tabs, 5 px in, 1 px border).
const double tabBarExtent = 46 + 10 + 2;

/// Height of the rail in landscape: four tabs, 4 px apart.
const double railExtent = 4 * 46 + 3 * 4 + 10 + 2;

/// Where the landscape rail's top sits: in line with the first content
/// under the top bar, or higher when the screen is too short for that.
double railTop(BuildContext context) {
  final mq = MediaQuery.of(context);
  final want = mq.padding.top + 48 + BlinkSpace.gap;
  final most = mq.size.height - railExtent - BlinkSpace.gap - mq.padding.bottom;
  return want.clamp(0, most < 0 ? 0 : most).toDouble();
}

/// The page margins every screen shares (v5 alignment rules): 16 at both
/// sides in portrait, with room for the bar at the foot; in landscape 26
/// on the camera side and room for the rail on the right.
EdgeInsets pageInsets(BuildContext context) {
  final pad = MediaQuery.paddingOf(context);
  if (context.layoutClass == LayoutClass.landscape) {
    return EdgeInsets.fromLTRB(
      pad.left > BlinkSpace.edgeLandscape - 10
          ? pad.left + 10
          : BlinkSpace.edgeLandscape,
      0,
      10 + pad.right + 46 + 12 + BlinkSpace.gap,
      tabBarFoot(context),
    );
  }
  return EdgeInsets.fromLTRB(
    BlinkSpace.edge,
    0,
    BlinkSpace.edge,
    tabBarClearance(context),
  );
}

/// The portrait bar's distance from the screen's foot: the system's
/// gesture area and no more, or 8 px where there is none.
double tabBarFoot(BuildContext context) {
  final inset = MediaQuery.paddingOf(context).bottom;
  return inset > 0 ? inset : 8;
}

/// Room a tab page leaves at its foot: clear of the bar in portrait (the
/// bar, its foot and one 12 px gap); in landscape just the foot.
double tabBarClearance(BuildContext context) =>
    context.layoutClass == LayoutClass.landscape
    ? tabBarFoot(context)
    : tabBarFoot(context) + tabBarExtent + BlinkSpace.gap;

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

/// A page: the top bar (title centred, an optional back circle and
/// action), then blocks 12 apart on the shared edge lines. Section labels
/// carry their own space.
class BlinkPage extends StatelessWidget {
  const BlinkPage({
    super.key,
    required this.title,
    required this.children,
    this.back = false,
    this.root = false,
    this.action,
    this.leading,
    this.tray,
    this.body,
  });

  final String title;
  final List<Widget> children;

  /// In place of the scrolling [children]: a body laid out on the page
  /// margins that scrolls only where it chooses (a fixed side panel next
  /// to a list). Its top sits level with the landscape rail.
  final Widget? body;
  final bool back;

  /// A bar pinned to the page's foot, over the list (Save / Discard); the
  /// list keeps room for it so nothing hides under it.
  final Widget? tray;

  /// A tab's root page: its list answers re-tap to top.
  final bool root;
  final Widget? action;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final insets = pageInsets(context);
    final top = MediaQuery.paddingOf(context).top;
    return Scaffold(
      body: Column(
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(insets.left, top, insets.right, 0),
            child: BlinkTopBar(
              title: title,
              back: back,
              leading: leading,
              trailing: action,
            ),
          ),
          Expanded(
            child: Stack(
              children: [
                if (body != null)
                  Positioned.fill(
                    child: Padding(
                      padding: insets.copyWith(
                        top: context.layoutClass == LayoutClass.landscape
                            ? railTop(context) - top - 48
                            : BlinkSpace.gap,
                        bottom: 0,
                      ),
                      child: body,
                    ),
                  )
                else
                  Positioned.fill(
                    child: ListView(
                      controller: root ? TabScroll.of(context) : null,
                      padding: insets.copyWith(
                        top: 0,
                        bottom:
                            insets.bottom +
                            (tray == null ? 0 : 104 + BlinkSpace.gap),
                      ),
                      children: [
                        if (context.layoutClass == LayoutClass.expanded)
                          _TwoColumns(children: children)
                        else
                          ...spaced(children),
                      ],
                    ),
                  ),
                if (tray != null)
                  Positioned(
                    left: insets.left,
                    right: insets.right,
                    bottom: insets.bottom,
                    child: tray!,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// [children] with the 12 px gap between blocks; a section label brings
/// its own space, and the first block starts 12 under the top bar.
List<Widget> spaced(List<Widget> children) => [
  for (var i = 0; i < children.length; i++) ...[
    if (children[i] is! BlinkSection &&
        (i == 0 || children[i - 1] is! BlinkSection))
      const SizedBox(height: BlinkSpace.gap),
    children[i],
  ],
];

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
