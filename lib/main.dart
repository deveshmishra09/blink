import 'package:material_ui/material_ui.dart';

/// Entrypoint of the Settings, onboarding and Home UI (MainActivity).
void main() {
  runApp(
    const MaterialApp(
      title: 'Blink',
      home: Scaffold(body: Center(child: Text('Blink'))),
    ),
  );
}
