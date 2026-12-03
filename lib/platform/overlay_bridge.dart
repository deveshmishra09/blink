import 'dart:convert';

import '../application/engine_commands.dart';
import '../domain/break_state.dart';
import '../domain/settings.dart';
import 'pigeon/messages.g.dart' as p;

/// What the overlay renders: one engine session plus the settings it uses.
typedef OverlayView = ({
  BreakSession session,
  Settings settings,
  bool fullScreen,
});

/// The overlay engine's view of the host, behind an interface for tests.
abstract interface class OverlayBridge {
  /// The command to render now; null when nothing is to be shown.
  Future<OverlayView?> current();

  /// The exit animation finished.
  Future<void> closed();

  Future<void> press(OverlayButton button);

  /// Updates while the overlay is up (strip to break, closing).
  void listen({
    required void Function(OverlayView view) onView,
    required void Function() onClosing,
  });
}

OverlayView viewOf(p.OverlayCommand c) => (
  session: BreakSession.fromJson(
    jsonDecode(c.sessionJson) as Map<String, Object?>,
  ),
  settings: Settings.fromJson(
    jsonDecode(c.settingsJson) as Map<String, Object?>,
  ),
  fullScreen: c.fullScreen,
);

final class PigeonOverlayBridge implements OverlayBridge, p.UiEvents {
  PigeonOverlayBridge({p.OverlayHost? host, p.EngineCommands? engine})
    : _host = host ?? p.OverlayHost(),
      _engine = engine ?? p.EngineCommands();

  final p.OverlayHost _host;
  final p.EngineCommands _engine;
  void Function(OverlayView view)? _onView;
  void Function()? _onClosing;

  @override
  Future<OverlayView?> current() async {
    final c = await _host.current();
    return c == null ? null : viewOf(c);
  }

  @override
  Future<void> closed() => _host.closed();

  @override
  Future<void> press(OverlayButton button) =>
      _engine.overlayAction(switch (button) {
        OverlayButton.start => p.OverlayAction.start,
        OverlayButton.snooze => p.OverlayAction.snooze,
        OverlayButton.skip => p.OverlayAction.skip,
        OverlayButton.end => p.OverlayAction.end,
      });

  @override
  void listen({
    required void Function(OverlayView view) onView,
    required void Function() onClosing,
  }) {
    _onView = onView;
    _onClosing = onClosing;
    p.UiEvents.setUp(this);
  }

  @override
  void onOverlay(p.OverlayCommand command) => _onView?.call(viewOf(command));

  @override
  void onOverlayClosing() => _onClosing?.call();

  // The controller removes the window itself when hiding.
  @override
  void onOverlayHidden() {}

  // Status is for the Settings engine.
  @override
  void onStatus(p.StatusMessage status) {}
}
