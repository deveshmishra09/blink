import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/settings.dart';
import '../domain/status.dart';
import '../platform/ui_bridge.dart';

/// Overridden in `main` with [PigeonUiBridge] and in tests with a fake.
final uiBridgeProvider = Provider<UiBridge>(
  (ref) => throw StateError('uiBridgeProvider must be overridden'),
);

/// The settings the engine holds (desktop `SETTINGS_GET`).
final savedSettingsProvider = AsyncNotifierProvider<SavedSettings, Settings>(
  SavedSettings.new,
);

final class SavedSettings extends AsyncNotifier<Settings> {
  @override
  Future<Settings> build() => ref.read(uiBridgeProvider).settings();

  /// Desktop `SETTINGS_SET`; the engine validates and applies side effects.
  Future<void> save(Settings settings) async {
    final bridge = ref.read(uiBridgeProvider);
    await bridge.saveSettings(settings);
    state = AsyncData(await bridge.settings());
  }

  Future<void> _queue = Future.value();

  /// Instant apply: shows [settings] at once, then saves in order behind
  /// any earlier edit. The engine's validated copy replaces it when done.
  Future<void> apply(Settings settings) {
    state = AsyncData(settings);
    return _queue = _queue.catchError((Object _) {}).then((_) async {
      final bridge = ref.read(uiBridgeProvider);
      await bridge.saveSettings(settings);
      if (state.value == settings) state = AsyncData(await bridge.settings());
    });
  }
}

/// Current status, then every change the engine publishes.
final statusProvider = StreamProvider<Status>((ref) async* {
  final bridge = ref.watch(uiBridgeProvider);
  yield await bridge.status();
  yield* bridge.statusChanges;
});

final appInitializedProvider = AsyncNotifierProvider<AppInitialized, bool>(
  AppInitialized.new,
);

final class AppInitialized extends AsyncNotifier<bool> {
  @override
  Future<bool> build() => ref.read(uiBridgeProvider).appInitialized();

  Future<void> complete() async {
    await ref.read(uiBridgeProvider).setAppInitialized();
    state = const AsyncData(true);
  }
}

/// Re-read on every resume (FR-UI-2), since the user grants them elsewhere.
final permissionsProvider =
    AsyncNotifierProvider<PermissionsNotifier, Permissions>(
      PermissionsNotifier.new,
    );

final class PermissionsNotifier extends AsyncNotifier<Permissions> {
  @override
  Future<Permissions> build() => ref.read(uiBridgeProvider).permissions();

  Future<void> refresh() => refreshed();

  /// Re-reads the permissions and returns them.
  Future<Permissions> refreshed() async {
    final p = await ref.read(uiBridgeProvider).permissions();
    state = AsyncData(p);
    return p;
  }
}

final appVersionProvider = FutureProvider<AppVersion>(
  (ref) => ref.watch(uiBridgeProvider).appInfo(),
);
