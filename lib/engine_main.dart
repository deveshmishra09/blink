import 'package:flutter/widgets.dart';

/// Entrypoint of the headless engine run by BreakService (PRD 3.3).
///
/// The break engine, its driver and persistence are wired here in M2 and M3.
@pragma('vm:entry-point')
void engineMain() {
  WidgetsFlutterBinding.ensureInitialized();
}
