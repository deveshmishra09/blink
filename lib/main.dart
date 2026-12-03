import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'platform/ui_bridge.dart';
import 'presentation/app.dart';
import 'presentation/licenses.dart';
import 'presentation/providers.dart';

// Secondary entrypoints must be reachable from main to be compiled into the
// release snapshot; the service and overlay start them by name.
export 'engine_main.dart' show engineMain;
export 'overlay_main.dart' show overlayMain;

/// Entrypoint of the Settings, onboarding and Home UI (MainActivity).
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  registerLicenses();
  runApp(
    ProviderScope(
      overrides: [uiBridgeProvider.overrideWithValue(PigeonUiBridge())],
      child: const BlinkApp(),
    ),
  );
}
