import 'dart:async';

import '../domain/break_engine.dart';
import '../domain/break_state.dart';
import '../domain/engine_io.dart';
import '../domain/idle_state.dart';
import '../domain/settings.dart';
import '../domain/status.dart';
import '../domain/widget_model.dart';
import 'logger.dart';
import 'runtime_snapshot.dart';
import 'settings_repository.dart';

/// Effects the engine cannot perform itself: overlay, sound, notifications,
/// auto-launch, status surfaces (PRD 3.4 PlatformEffects).
abstract interface class EnginePlatform {
  Future<void> perform(Effect effect);

  /// [widget] is what the home-screen widgets show (domain/widget_model).
  Future<void> updateStatus(Status status, WidgetModel widget);
}

typedef PeriodicTimerFactory = Timer Function(
  Duration period,
  void Function(Timer) callback,
);

/// Owns the single [BreakState] and [Settings] and applies inputs one at a
/// time (PRD FR-ENG-3), like BreakTimer's main process.
final class EngineDriver {
  EngineDriver({
    required this.settingsRepository,
    required this.runtimeStore,
    required this.platform,
    required this.log,
    required this.bootCount,
    DateTime Function()? clock,
    PeriodicTimerFactory? periodicTimer,
  }) : _clock = clock ?? DateTime.now,
       _periodicTimer = periodicTimer ?? Timer.periodic;

  final SettingsRepository settingsRepository;
  final RuntimeSnapshotStore runtimeStore;
  final EnginePlatform platform;
  final RollingLogger log;
  final int bootCount;
  final DateTime Function() _clock;
  final PeriodicTimerFactory _periodicTimer;

  /// Runtime is saved at least this often while ticking (FR-BG-12).
  static const Duration runtimeSaveInterval = Duration(seconds: 30);

  late Settings _settings;
  late BreakState _state;
  bool _appInitialized = false;
  IdleState _idle = IdleState.active;
  bool _inCall = false;
  bool _interactive = false;
  Timer? _ticker;
  Status? _status;
  WidgetModel? _widget;
  Map<String, Object?>? _lastSavedRuntime;
  DateTime? _lastRuntimeSaveAt;
  Future<void> _queue = Future.value();
  final StreamController<Status> _statusController =
      StreamController<Status>.broadcast();

  Settings get settings => _settings;
  BreakState get state => _state;
  bool get appInitialized => _appInitialized;
  bool get ticking => _ticker != null;
  Status? get status => _status;

  /// What `settings.json` holds right now.
  StoredSettings get storedSettings => StoredSettings(
    settings: _settings,
    appInitialized: _appInitialized,
    disableEndTime: _state.disableEndTime,
  );
  Stream<Status> get statusChanges => _statusController.stream;

  /// Loads settings, restores or initialises the scheduler and starts
  /// ticking if the screen is interactive (PRD 4.3).
  Future<void> start({
    required bool interactive,
    IdleState idle = IdleState.active,
    bool inCall = false,
  }) => _enqueue(() async {
    _idle = idle;
    _inCall = inCall;
    final stored = await settingsRepository.load();
    _settings = stored.settings;
    _appInitialized = stored.appInitialized;

    final restored = await runtimeStore.restore(bootCount);
    _state =
        restored ??
        BreakState(
          lastCompletedBreakTime: _clock(),
          disableEndTime: stored.disableEndTime,
        );
    // Writes the current schema back, as store.ts saves migrated settings.
    await _saveSettings();

    if (restored != null) {
      log.info('Restored runtime state');
      final session = restored.session;
      if (restored.havingBreak && session != null && !session.hidden) {
        await platform.perform(
          session.phase == BreakPhase.strip
              ? ShowStrip(session)
              : ShowBreak(session, fullScreen: _settings.showBackdrop),
        );
      }
      await _publishStatus();
    } else {
      await _apply(InitBreaks(_clock()));
    }
    await _setInteractive(interactive);
  });

  /// Applies an input built at the moment it runs.
  Future<void> dispatch(EngineInput Function(DateTime now) input) =>
      _enqueue(() => _apply(input(_clock())));

  /// Completes when every input queued before this call has been applied.
  Future<void> flush() => _enqueue(() async {});

  Future<void> saveSettings(Settings next) =>
      dispatch((now) => SaveSettings(now, next));

  Future<void> setAppInitialized() => _enqueue(() async {
    _appInitialized = true;
    await _saveSettings();
  });

  /// Screen on or off (FR-BG-8): ticks only while interactive.
  Future<void> setScreen({required bool interactive, IdleState? idle}) =>
      _enqueue(() async {
        if (idle != null) _idle = idle;
        await _setInteractive(interactive);
      });

  /// Screen, keyguard and call state together, as the host reports them.
  Future<void> setDevice({
    required bool interactive,
    required IdleState idle,
    required bool inCall,
  }) => _enqueue(() async {
    _idle = idle;
    _inCall = inCall;
    await _setInteractive(interactive);
  });

  /// Keyguard or call state changed while the screen is on.
  Future<void> setIdleAndCall({IdleState? idle, bool? inCall}) =>
      _enqueue(() async {
        if (idle != null) _idle = idle;
        if (inCall != null) _inCall = inCall;
        if (_interactive) await _tick();
      });

  /// Quit (FR-BG-18): close any overlay, stop, remember the quit.
  Future<void> quit() => _enqueue(() async {
    _stopTicker();
    if (_state.havingBreak) await platform.perform(const CloseOverlay());
    log.info('Quit');
    await _saveRuntime(quit: true);
  });

  /// Service destroyed without Quit: stop and save.
  Future<void> stop() => _enqueue(() async {
    _stopTicker();
    await _saveRuntime();
  });

  Future<void> dispose() async {
    await stop();
    await _statusController.close();
  }

  // ---- internals -----------------------------------------------------------

  Future<void> _enqueue(Future<void> Function() task) {
    final next = _queue.then((_) => task());
    // Keep the queue alive after a failure; the caller still sees the error.
    _queue = next.catchError((Object e, StackTrace s) {
      log.error('Engine task failed: $e\n$s');
    });
    return next;
  }

  Future<void> _setInteractive(bool interactive) async {
    _interactive = interactive;
    if (interactive) {
      await _tick();
      _ticker ??= _periodicTimer(const Duration(seconds: 1), (_) {
        unawaited(_enqueue(_tick));
      });
    } else {
      _stopTicker();
      await _saveRuntime();
    }
  }

  void _stopTicker() {
    _ticker?.cancel();
    _ticker = null;
  }

  Future<void> _tick() => _apply(Tick(_clock(), idle: _idle, inCall: _inCall));

  Future<void> _apply(EngineInput input) async {
    final beforeSettings = _settings;
    final beforeDisable = _state.disableEndTime;
    final result = reduce(_state, _settings, input);
    _state = result.state;
    _settings = result.settings;

    // Persist before any platform effect (B08).
    if (_settings != beforeSettings || _state.disableEndTime != beforeDisable) {
      await _saveSettings();
    }
    await _saveRuntimeIfNeeded();

    for (final effect in result.effects) {
      switch (effect) {
        case LogLine(:final message):
          log.info(message);
        case PersistSettings():
          break; // saved above
        default:
          await platform.perform(effect);
      }
    }
    await _publishStatus();
  }

  Future<void> _publishStatus() async {
    final now = _clock();
    final next = computeStatus(_state, _settings, now, idle: _idle);
    final widget = widgetModelOf(next, _settings, now);
    if (next == _status && widget == _widget) return;
    final changed = next != _status;
    _status = next;
    _widget = widget;
    if (changed) _statusController.add(next);
    await platform.updateStatus(next, widget);
  }

  Future<void> _saveSettings() => settingsRepository.save(storedSettings);

  /// Saves when anything but `lastTick` changed, or every 30 s.
  Future<void> _saveRuntimeIfNeeded() async {
    final comparable = _state.toJson()..remove('lastTick');
    final last = _lastRuntimeSaveAt;
    final stale =
        last == null || _clock().difference(last) >= runtimeSaveInterval;
    if (stale || !_sameJson(comparable, _lastSavedRuntime)) {
      await _saveRuntime();
    }
  }

  Future<void> _saveRuntime({bool quit = false}) async {
    await runtimeStore.save(
      RuntimeSnapshot(
        bootCount: bootCount,
        state: _state,
        lastStopWasQuit: quit,
      ),
    );
    _lastSavedRuntime = _state.toJson()..remove('lastTick');
    _lastRuntimeSaveAt = _clock();
  }

  static bool _sameJson(Map<String, Object?> a, Map<String, Object?>? b) {
    if (b == null || a.length != b.length) return false;
    for (final key in a.keys) {
      final x = a[key];
      final y = b[key];
      if (x is Map<String, Object?> && y is Map<String, Object?>) {
        if (!_sameJson(x, y)) return false;
      } else if (x != y) {
        return false;
      }
    }
    return true;
  }
}
