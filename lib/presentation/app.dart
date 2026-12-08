import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/settings.dart';
import 'layout.dart';
import 'onboarding/onboarding_screen.dart';
import 'providers.dart';
import 'shell.dart';
import 'theme.dart';
import 'widgets/toast.dart';

/// Root of MainActivity's engine.
class BlinkApp extends ConsumerStatefulWidget {
  const BlinkApp({super.key});

  @override
  ConsumerState<BlinkApp> createState() => _BlinkAppState();
}

class _BlinkAppState extends ConsumerState<BlinkApp> {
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

  Future<void> _openRequestedRoute() async {
    final route = await ref.read(uiBridgeProvider).initialRoute();
    if (route != 'settings') return;
    if (!await ref.read(appInitializedProvider.future)) return;
    ref.read(shellTabProvider.notifier).go(3);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final initialized = ref.watch(appInitializedProvider);
    final settings = ref.watch(savedSettingsProvider).value;
    final highlight = settings?.highlightColor ?? HighlightColor.sage;
    return MaterialApp(
      title: 'Blink',
      theme: blinkTheme(Brightness.light, highlight: highlight),
      darkTheme: blinkTheme(Brightness.dark, highlight: highlight),
      themeMode: switch (settings?.appTheme ?? AppTheme.device) {
        AppTheme.device => ThemeMode.system,
        AppTheme.light => ThemeMode.light,
        AppTheme.dark => ThemeMode.dark,
      },
      // Design pixels: 320 fill the phone's width, as in v2-final.
      // Status bar icons follow the app's theme, not the phone's, when a
      // light or dark theme is chosen in Settings.
      builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: Theme.of(context).brightness == Brightness.dark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
        child: DesignScale(child: BlinkToastHost.over(child!)),
      ),
      home: initialized.when(
        loading: () =>
            const Scaffold(body: Center(child: CircularProgressIndicator())),
        error: (e, _) => Scaffold(body: Center(child: Text('$e'))),
        data: (done) => done ? const AppShell() : const OnboardingScreen(),
      ),
    );
  }
}
