import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/settings.dart';

import 'home/home_screen.dart';
import 'onboarding/onboarding_screen.dart';
import 'providers.dart';
import 'settings/settings_screen.dart';
import 'theme.dart';

/// Root of MainActivity's engine.
class BlinkApp extends ConsumerStatefulWidget {
  const BlinkApp({super.key});

  @override
  ConsumerState<BlinkApp> createState() => _BlinkAppState();
}

class _BlinkAppState extends ConsumerState<BlinkApp> {
  final _navigator = GlobalKey<NavigatorState>();
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // Permissions are granted in system screens: re-check on resume. A
    // resume can also carry a route (tile long-press, notification action).
    _lifecycle = AppLifecycleListener(
      onResume: () {
        ref.read(permissionsProvider.notifier).refresh();
        _openRequestedRoute();
      },
    );
    WidgetsBinding.instance.addPostFrameCallback((_) => _openRequestedRoute());
  }

  bool _settingsOpen = false;

  Future<void> _openRequestedRoute() async {
    final route = await ref.read(uiBridgeProvider).initialRoute();
    if (route != 'settings' || _settingsOpen) return;
    if (!await ref.read(appInitializedProvider.future)) return;
    _settingsOpen = true;
    await _navigator.currentState?.push(
      MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
    );
    _settingsOpen = false;
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final initialized = ref.watch(appInitializedProvider);
    final highlight =
        ref.watch(savedSettingsProvider).value?.highlightColor ??
        HighlightColor.sage;
    return MaterialApp(
      navigatorKey: _navigator,
      title: 'Blink',
      theme: blinkTheme(Brightness.light, highlight: highlight),
      darkTheme: blinkTheme(Brightness.dark, highlight: highlight),
      home: initialized.when(
        loading: () =>
            const Scaffold(body: Center(child: CircularProgressIndicator())),
        error: (e, _) => Scaffold(body: Center(child: Text('$e'))),
        data: (done) => done ? const HomeScreen() : const OnboardingScreen(),
      ),
    );
  }
}
