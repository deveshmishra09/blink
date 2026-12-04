import 'package:material_ui/material_ui.dart';

import 'platform/overlay_bridge.dart';
import 'presentation/layout.dart';
import 'presentation/overlay/overlay_screen.dart';
import 'presentation/theme.dart';

/// Entrypoint of the break overlay engine (PRD 6.4), started by
/// OverlayController in its own window.
@pragma('vm:entry-point')
void overlayMain() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(OverlayApp(bridge: PigeonOverlayBridge()));
}

class OverlayApp extends StatelessWidget {
  const OverlayApp({required this.bridge, this.clock, super.key});

  final OverlayBridge bridge;
  final DateTime Function()? clock;

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    color: Colors.transparent,
    theme: blinkTheme(Brightness.dark),
    // Text grows with the system scale up to 1.3 (FR-OVL-11).
    builder: (context, child) => DesignScale(
      fromDisplay: true,
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.3,
        child: child!,
      ),
    ),
    home: Material(
      type: MaterialType.transparency,
      child: OverlayScreen(bridge: bridge, clock: clock),
    ),
  );
}
