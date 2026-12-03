import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../application/engine_commands.dart';
import '../../domain/break_state.dart';
import '../../platform/overlay_bridge.dart';
import 'break_card.dart';
import 'strip.dart';

/// Root of the overlay engine (PRD FR-OVL-1): strip, break card, closing.
class OverlayScreen extends StatefulWidget {
  const OverlayScreen({required this.bridge, this.clock, super.key});

  final OverlayBridge bridge;

  /// Injected in tests; the wall clock otherwise.
  final DateTime Function()? clock;

  @override
  State<OverlayScreen> createState() => _OverlayScreenState();
}

class _OverlayScreenState extends State<OverlayScreen> {
  static const exitDuration = Duration(milliseconds: 500);

  OverlayView? _view;
  bool _closing = false;
  Timer? _timer;
  DateTime _now = DateTime.now();

  DateTime _clock() => (widget.clock ?? DateTime.now)();

  @override
  void initState() {
    super.initState();
    _now = _clock();
    // 50 ms, the progress update rate of FR-OVL-6; animations still run
    // per frame on their own.
    _timer = Timer.periodic(const Duration(milliseconds: 50), (_) {
      if (_view != null) setState(() => _now = _clock());
    });
    widget.bridge.listen(
      onView: (v) => setState(() {
        _view = v;
        _closing = false;
      }),
      onClosing: _close,
    );
    widget.bridge.current().then((v) {
      if (mounted && v != null) setState(() => _view = v);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _close() async {
    if (_closing) return;
    setState(() => _closing = true);
    await Future<void>.delayed(exitDuration);
    if (!mounted) return;
    setState(() => _view = null);
    await widget.bridge.closed();
  }

  @override
  Widget build(BuildContext context) {
    final view = _view;
    if (view == null) return const SizedBox.shrink();
    void press(OverlayButton b) => widget.bridge.press(b);
    return switch (view.session.phase) {
      BreakPhase.strip => BreakStrip(
        session: view.session,
        settings: view.settings,
        now: _now,
        closing: _closing,
        onPressed: press,
      ),
      BreakPhase.breaking => BreakCardOverlay(
        session: view.session,
        settings: view.settings,
        fullScreen: view.fullScreen,
        now: _now,
        closing: _closing,
        onPressed: press,
      ),
    };
  }
}
