import 'package:material_ui/material_ui.dart';

// Secondary entrypoints must be reachable from main to be compiled into the
// release snapshot; the service and overlay start them by name.
export 'engine_main.dart' show engineMain;
export 'overlay_main.dart' show overlayMain;

/// Entrypoint of the Settings, onboarding and Home UI (MainActivity).
void main() {
  runApp(
    const MaterialApp(
      title: 'Blink',
      home: Scaffold(body: Center(child: Text('Blink'))),
    ),
  );
}
