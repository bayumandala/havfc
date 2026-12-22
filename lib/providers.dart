import 'dart:async';
import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:drift/drift.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show User;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'data/local/database.dart';
import 'data/local/match_store.dart';
import 'data/remote/app_update_service.dart';
import 'data/remote/supabase_service.dart';
import 'data/remote/sync_engine.dart';
import 'data/repository.dart';
import 'domain/models/account_state.dart';
import 'domain/models/app_update.dart';
import 'domain/models/match_metrics.dart';
import 'domain/services/analytics_engine.dart';
import 'domain/services/pitch_calibrator.dart';
import 'domain/services/pitch_display.dart';
import 'domain/services/track_interpolation.dart';

export 'domain/models/app_update.dart';

// ---------- Infrastructure ----------

final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('overridden in main'),
);

final matchStoreProvider = Provider<MatchStore>(
  (ref) => throw UnimplementedError('overridden in main'),
);

final supabaseProvider = Provider<SupabaseService?>((ref) => null);

final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

final repositoryProvider = Provider<HavfcRepository>((ref) {
  return HavfcRepository(
    ref.watch(databaseProvider),
    ref.watch(matchStoreProvider),
    remote: ref.watch(supabaseProvider),
    onChanged: () =>
        unawaited(ref.read(syncControllerProvider.notifier).autoSync()),
  );
});

// ---------- Streams ----------

final venuesProvider = StreamProvider<List<Venue>>((ref) {
  return ref.watch(repositoryProvider).watchVenues();
});

final matchesProvider = StreamProvider<List<Match>>((ref) {
  return ref.watch(repositoryProvider).watchMatches();
});

// ---------- App update ----------

final installedAppVersionProvider = FutureProvider<String>(
  (ref) => AppUpdateService().installedVersion(),
);

final appUpdateProvider = NotifierProvider<AppUpdateNotifier, AppUpdateState>(
  AppUpdateNotifier.new,
);

class AppUpdateNotifier extends Notifier<AppUpdateState> {
  final _service = AppUpdateService();
  Future<void>? _pendingCheck;
  bool _reportCheckError = false;
  bool _openingBrowser = false;
  String? _apkPath;

  @override
  AppUpdateState build() {
    unawaited(
      Future<void>.microtask(() async {
        if (ref.mounted) await _check(manual: false, startup: true);
      }),
    );
    return const AppUpdateState(AppUpdateStatus.idle);
  }

  Future<void> checkForUpdate() => _check(manual: true);

  bool get _busy =>
      _openingBrowser ||
      state.status == AppUpdateStatus.checking ||
      state.status == AppUpdateStatus.downloading ||
      state.status == AppUpdateStatus.installing;

  Future<void> _check({required bool manual, bool startup = false}) async {
    final pending = _pendingCheck;
    if (pending != null) {
      _reportCheckError |= manual;
      return pending;
    }
    if (_busy) return;
    _reportCheckError = manual;
    final previousRelease = state.release;
    final operation = Future<void>.microtask(() async {
      try {
        if (startup && _service.canInstallApk) await _service.cleanCache();
        final release = await _service.check();
        if (!ref.mounted) return;
        if (release?.version != previousRelease?.version ||
            release?.apkUrl != previousRelease?.apkUrl) {
          _apkPath = null;
        }
        if (release == null) {
          state = const AppUpdateState(AppUpdateStatus.upToDate);
        } else {
          _showRelease(release);
        }
      } catch (_) {
        if (!ref.mounted) return;
        state = _reportCheckError
            ? AppUpdateState(
                AppUpdateStatus.error,
                release: previousRelease,
                error: AppUpdateError.checkFailed,
              )
            : const AppUpdateState(AppUpdateStatus.idle);
      } finally {
        _pendingCheck = null;
      }
    });
    _pendingCheck = operation;
    state = AppUpdateState(AppUpdateStatus.checking, release: previousRelease);
    await operation;
  }

  Future<void> downloadUpdate() async {
    final release = state.release;
    if (_busy || release == null) return;
    final url = release.apkUrl;
    if (!_service.canInstallApk || url == null) {
      _openingBrowser = true;
      try {
        await _service.openRelease(release.releaseUrl);
        if (ref.mounted) _showRelease(release);
      } catch (_) {
        _showError(release, AppUpdateError.browserUnavailable);
      } finally {
        _openingBrowser = false;
      }
      return;
    }

    _apkPath = null;
    state = AppUpdateState(AppUpdateStatus.downloading, release: release);
    final progress = ValueNotifier<double?>(null);
    progress.addListener(() {
      if (ref.mounted) {
        state = AppUpdateState(
          AppUpdateStatus.downloading,
          release: release,
          progress: progress.value,
        );
      }
    });
    try {
      _apkPath = await _service.download(url, progress);
      if (ref.mounted) _showRelease(release);
    } catch (error) {
      _showError(
        release,
        error is AppUpdateError ? error : AppUpdateError.downloadFailed,
      );
    } finally {
      progress.dispose();
    }
  }

  Future<void> installUpdate() async {
    final release = state.release;
    final path = _apkPath;
    if (_busy || release == null || path == null) return;
    state = AppUpdateState(AppUpdateStatus.installing, release: release);
    try {
      await _service.installApk(path);
      if (ref.mounted) _showRelease(release);
    } catch (error) {
      _showError(
        release,
        error is AppUpdateError ? error : AppUpdateError.installFailed,
      );
    }
  }

  void _showRelease(AppUpdateRelease release) {
    state = AppUpdateState(
      _apkPath == null
          ? AppUpdateStatus.updateAvailable
          : AppUpdateStatus.readyToInstall,
      release: release,
    );
  }

  void _showError(AppUpdateRelease release, AppUpdateError error) {
    if (ref.mounted) {
      state = AppUpdateState(
        AppUpdateStatus.error,
        release: release,
        error: error,
      );
    }
  }
}

// ---------- Settings ----------

class AppSettings {
  final double sprintThresholdKmh;
  final double maxHr;

  const AppSettings({this.sprintThresholdKmh = 25.2, this.maxHr = 190});

  AnalyticsConfig get analytics =>
      AnalyticsConfig(sprintThresholdKmh: sprintThresholdKmh, maxHr: maxHr);

  AppSettings copyWith({double? sprintThresholdKmh, double? maxHr}) =>
      AppSettings(
        sprintThresholdKmh: sprintThresholdKmh ?? this.sprintThresholdKmh,
        maxHr: maxHr ?? this.maxHr,
      );
}

class SettingsNotifier extends Notifier<AppSettings> {
  static const _kSprint = 'sprint_threshold_kmh';
  static const _kMaxHr = 'max_hr';

  @override
  AppSettings build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    return AppSettings(
      sprintThresholdKmh:
          prefs.getDouble(_kSprint) ?? const AppSettings().sprintThresholdKmh,
      maxHr: prefs.getDouble(_kMaxHr) ?? const AppSettings().maxHr,
    );
  }

  void setSprintThreshold(double kmh) {
    ref.read(sharedPreferencesProvider).setDouble(_kSprint, kmh);
    state = state.copyWith(sprintThresholdKmh: kmh);
  }

  void setMaxHr(double bpm) {
    ref.read(sharedPreferencesProvider).setDouble(_kMaxHr, bpm);
    state = state.copyWith(maxHr: bpm);
  }
}

final settingsProvider = NotifierProvider<SettingsNotifier, AppSettings>(
  SettingsNotifier.new,
);

// ---------- Account and sync ----------

final accountProvider = AsyncNotifierProvider<AccountController, AccountState>(
  AccountController.new,
);

class AccountController extends AsyncNotifier<AccountState> {
  static const _logoutKey = 'pending_account_logout';

  HavfcRepository get _repo => ref.read(repositoryProvider);
  SupabaseService? get _remote => ref.read(supabaseProvider);
  SharedPreferences get _prefs => ref.read(sharedPreferencesProvider);
  SyncController get _sync => ref.read(syncControllerProvider.notifier);
  bool _busy = false;

  @override
  Future<AccountState> build() async {
    final service = ref.watch(supabaseProvider);
    if (service == null) return const AccountState(googleAvailable: false);
    service.logout = () => signOut();
    final lifecycle = AppLifecycleListener(
      onResume: () {
        if (!_busy) unawaited(_sync.autoSync(resume: true));
      },
    );
    ref.onDispose(() {
      lifecycle.dispose();
      service.logout = null;
    });
    final interruptedLogout = _prefs.getString(_logoutKey);
    if (interruptedLogout != null) {
      await _repo.exclusive(() => _finishLogout());
    }
    final user = service.currentUser;
    if (user == null) return const AccountState(googleAvailable: true);
    final account = await _activate(user);
    unawaited(_sync.autoSync());
    return account;
  }

  Future<void> signInWithGoogle() async {
    final service = _remote;
    if (service == null) {
      throw const AccountFailure(AccountFailureCode.unavailable);
    }
    if (_busy) return;
    _busy = true;
    final previous = state.asData?.value;
    state = const AsyncLoading();
    try {
      final interruptedLogout = _prefs.getString(_logoutKey);
      if (interruptedLogout != null) {
        await _repo.exclusive(() => _finishLogout());
      }
      final user = service.currentUser ?? await service.signInWithGoogle();
      if (user == null) {
        state = AsyncData(
          previous ?? const AccountState(googleAvailable: true),
        );
        return;
      }
      state = AsyncData(await _activate(user));
      unawaited(_sync.autoSync());
    } catch (_, stackTrace) {
      const error = AccountFailure(AccountFailureCode.authentication);
      state = AsyncError(error, stackTrace);
      throw error;
    } finally {
      _busy = false;
    }
  }

  Future<AccountState> _activate(User user) async {
    final metadata = user.userMetadata;
    final account = AccountState(
      googleAvailable: true,
      userId: user.id,
      email: user.email,
      displayName: (metadata?['full_name'] ?? metadata?['name']) as String?,
      avatarUrl: metadata?['avatar_url'] as String?,
    );
    await _repo.exclusive(() async {
      final db = _repo.db;
      await db.transaction(() async {
        await (db.update(
          db.venues,
        )..where((t) => t.userId.equals('local'))).write(
          VenuesCompanion(
            userId: Value(user.id),
            syncStatus: const Value('pending_upload'),
          ),
        );
        await (db.update(
          db.matches,
        )..where((t) => t.userId.equals('local'))).write(
          MatchesCompanion(
            userId: Value(user.id),
            syncStatus: const Value('pending_upload'),
          ),
        );
        final profile = await (db.select(
          db.userProfiles,
        )..where((t) => t.userId.equals(user.id))).getSingleOrNull();
        if (profile == null ||
            profile.email != account.email ||
            profile.displayName != account.displayName ||
            profile.avatarUrl != account.avatarUrl) {
          await db
              .into(db.userProfiles)
              .insertOnConflictUpdate(
                UserProfilesCompanion(
                  userId: Value(user.id),
                  email: Value(account.email),
                  displayName: Value(account.displayName),
                  avatarUrl: Value(account.avatarUrl),
                  syncStatus: const Value('pending_upload'),
                  editTimestamp: Value(_repo.newEditTimestamp()),
                  updatedAt: Value(DateTime.now().toUtc()),
                ),
              );
        }
      });
      _switchAccount(user.id);
    });
    return account;
  }

  void _switchAccount(String userId) {
    _repo.activeUserId = userId;
    ref.invalidate(venuesProvider);
    ref.invalidate(matchesProvider);
  }

  Future<int> pendingChanges() => _repo.exclusive(_pendingChanges);

  Future<int> _pendingChanges() async {
    final db = _repo.db;
    final id = _repo.activeUserId;
    if (id == 'local') return 0;
    final venues =
        await (db.select(db.venues)..where(
              (t) =>
                  t.userId.equals(id) &
                  (t.syncStatus.isNull() | t.syncStatus.equals('synced').not()),
            ))
            .get();
    final matches =
        await (db.select(db.matches)..where(
              (t) => t.userId.equals(id) & t.syncStatus.equals('synced').not(),
            ))
            .get();
    final profiles =
        await (db.select(db.userProfiles)..where(
              (t) => t.userId.equals(id) & t.syncStatus.equals('synced').not(),
            ))
            .get();
    return venues.length + matches.length + profiles.length;
  }

  Future<void> signOut({bool discardPending = false}) async {
    if (_busy) return;
    final userId = _prefs.getString(_logoutKey) ?? _repo.activeUserId;
    if (userId == 'local') return;
    _busy = true;
    final previous = state;
    final sync = _sync;
    try {
      await sync.pause();
      await _repo.exclusive(() async {
        if (!discardPending &&
            _prefs.getString(_logoutKey) == null &&
            await _pendingChanges() > 0) {
          throw const AccountFailure(AccountFailureCode.pendingChanges);
        }
        state = const AsyncLoading();
        if (!await _prefs.setString(_logoutKey, userId)) {
          throw const AccountFailure(AccountFailureCode.logout);
        }
        await _finishLogout();
        state = const AsyncData(AccountState(googleAvailable: true));
      });
      sync.reset();
    } on AccountFailure {
      state = previous;
      rethrow;
    } catch (_, stackTrace) {
      const error = AccountFailure(AccountFailureCode.logout);
      state = previous.asData != null
          ? previous
          : AsyncError(error, stackTrace);
      throw error;
    } finally {
      sync.unpause();
      _busy = false;
    }
  }

  Future<void> _finishLogout() async {
    _repo.accountCleanupPending = true;
    await _remote?.clearSession();
    await _repo.store.clearAccountFiles();
    final db = _repo.db;
    await db.transaction(() async {
      await db.delete(db.matches).go();
      await db.delete(db.venues).go();
      await db.delete(db.userProfiles).go();
    });
    for (final key in _prefs.getKeys()) {
      if (key == 'last_sync_at' || key.startsWith('last_sync_at:')) {
        if (!await _prefs.remove(key)) {
          throw const AccountFailure(AccountFailureCode.logout);
        }
      }
    }
    if (!await _prefs.remove(_logoutKey)) {
      throw const AccountFailure(AccountFailureCode.logout);
    }
    _switchAccount('local');
    _repo.accountCleanupPending = false;
  }
}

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

// ---------- Match helpers ----------

/// Recomputes metrics after split/config changes and returns fresh metrics.
Future<MatchMetrics?> recomputeMatchInPlace(
  HavfcRepository repo,
  Match match, {
  required SplitConfig splits,
  required AnalyticsConfig config,
}) async {
  final cache = await loadCache(repo, match.id);
  if (cache == null) return null;
  Venue? venue;
  if (match.venueId != null) {
    venue = await repo.venueById(match.venueId!);
  }
  await repo.recomputeMatch(
    match,
    cache,
    venue,
    splits: splits,
    config: config,
  );
  final fresh = await repo.matchById(match.id);
  if (fresh == null) return null;
  return metricsFromMatch(fresh);
}

MatchMetrics? metricsFromMatch(Match m) {
  try {
    return MatchMetrics.fromJson(
      Map<String, dynamic>.from(jsonDecode(m.metricsJson) as Map),
    );
  } catch (_) {
    return null;
  }
}

/// Persisted half split for [match], falling back to a no-gap midpoint.
SplitConfig splitForMatch(Match match, double maxT) {
  if (match.halfSplitJson != null) {
    try {
      return SplitConfig.fromJson(
        Map<String, dynamic>.from(jsonDecode(match.halfSplitJson!) as Map),
      );
    } catch (_) {
      // Fall through to the default split.
    }
  }
  return SplitConfig.noGap(maxT);
}

/// Loads parsed points + KDE grid cache for a match.
Future<TrackCache?> loadCache(HavfcRepository repo, String matchId) =>
    repo.store.loadTrackCache(matchId);

/// Derived positions for the GPS map, including estimated positions.
final gpsPlotPointsProvider = Provider.autoDispose
    .family<List<DisplayTrackPoint>, TrackCache>((ref, cache) {
  return interpolateTrackForDisplay(cache.points);
});

/// Derived positions for 2D replay, using only sources with pitch coordinates.
final replayPointsProvider = Provider.autoDispose
    .family<List<DisplayTrackPoint>, TrackCache>((ref, cache) {
  final projected = cache.points
      .where((point) => point.x != null && point.y != null)
      .toList();
  return interpolateTrackForDisplay(projected);
});

/// One set of in-pitch display data shared by the screen and PNG export.
final pitchDisplayProvider = Provider.autoDispose
    .family<PitchDisplayData?, ({TrackCache cache, Venue venue})>((ref, input) {
      final projection = VenueCorners.fromVenue(input.venue).homography;
      if (projection == null) return null;
      final points = ref.watch(gpsPlotPointsProvider(input.cache));
      return buildPitchDisplay(points, projection);
    });

final replayTelemetryProvider = Provider.autoDispose
    .family<ReplayTelemetry, TrackCache>((ref, cache) {
      return ReplayTelemetry(cache.points);
    });