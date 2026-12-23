import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/remote/sync_engine.dart';
import '../domain/models/account_state.dart';
import 'core_providers.dart';

final syncControllerProvider =
    AsyncNotifierProvider<SyncController, SyncReport?>(SyncController.new);

class SyncController extends AsyncNotifier<SyncReport?> {
  Future<void>? _running;
  final _elapsed = Stopwatch()..start();
  Duration? _lastAttempt;
  bool _queued = false;
  bool _paused = false;

  @override
  SyncReport? build() => null;

  Future<void> autoSync({bool resume = false}) {
    if (ref.read(supabaseProvider)?.isSignedIn != true) return Future.value();
    final last = _lastAttempt;
    if (resume &&
        last != null &&
        _elapsed.elapsed - last < const Duration(minutes: 5)) {
      return Future.value();
    }
    return syncNow();
  }

  Future<void> syncNow() {
    if (_paused) return Future.value();
    _queued = true;
    return _running ??= _drain().whenComplete(() => _running = null);
  }

  Future<void> _drain() async {
    while (_queued && !_paused) {
      _queued = false;
      final service = ref.read(supabaseProvider);
      if (service == null || !service.isSignedIn) {
        state = AsyncError(
          const AccountFailure(AccountFailureCode.unavailable),
          StackTrace.current,
        );
        return;
      }
      _lastAttempt = _elapsed.elapsed;
      state = const AsyncLoading();
      state = await AsyncValue.guard(
        () => SyncEngine(
          ref.read(repositoryProvider),
          service,
          ref.read(sharedPreferencesProvider),
        ).sync(),
      );
    }
  }

  Future<void> pause() async {
    _paused = true;
    _queued = false;
    await _running;
  }

  void unpause() => _paused = false;

  void reset() {
    _lastAttempt = null;
    state = const AsyncData(null);
  }
}
