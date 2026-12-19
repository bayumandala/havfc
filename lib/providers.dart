import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'data/local/database.dart';
import 'data/local/match_store.dart';
import 'data/remote/supabase_service.dart';
import 'data/remote/sync_engine.dart';
import 'data/repository.dart';
import 'domain/models/match_metrics.dart';
import 'domain/services/analytics_engine.dart';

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
  );
});

// ---------- Streams ----------

final venuesProvider = StreamProvider<List<Venue>>((ref) {
  return ref.watch(repositoryProvider).watchVenues();
});

final matchesProvider = StreamProvider<List<Match>>((ref) {
  return ref.watch(repositoryProvider).watchMatches();
});

// ---------- Settings ----------

class AppSettings {
  final double sprintThresholdKmh;
  final double maxHr;

  const AppSettings({
    this.sprintThresholdKmh = 25.2,
    this.maxHr = 190,
  });

  AnalyticsConfig get analytics => AnalyticsConfig(
        sprintThresholdKmh: sprintThresholdKmh,
        maxHr: maxHr,
      );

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

final settingsProvider =
    NotifierProvider<SettingsNotifier, AppSettings>(SettingsNotifier.new);

// ---------- Sync ----------

final syncControllerProvider =
    AsyncNotifierProvider<SyncController, SyncReport?>(SyncController.new);

class SyncController extends AsyncNotifier<SyncReport?> {
  @override
  Future<SyncReport?> build() async => null;

  Future<void> syncNow() async {
    final supabase = ref.read(supabaseProvider);
    if (supabase == null || !supabase.isSignedIn) {
      state = AsyncError(
        StateError('Login Supabase diperlukan untuk sinkronisasi.'),
        StackTrace.current,
      );
      return;
    }
    state = const AsyncLoading();
    state = await AsyncValue.guard(() {
      final engine = SyncEngine(
        ref.read(repositoryProvider),
        supabase,
        ref.read(sharedPreferencesProvider),
      );
      return engine.sync();
    });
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
  final cache = await repo.store.loadTrackCache(match.id);
  if (cache == null) return null;
  Venue? venue;
  if (match.venueId != null) {
    venue = await (repo.db.select(repo.db.venues)
          ..where((t) => t.id.equals(match.venueId!)))
        .getSingleOrNull();
  }
  await repo.recomputeMatch(match, cache, venue, splits: splits, config: config);
  final fresh = await repo.matchById(match.id);
  if (fresh == null) return null;
  return metricsFromMatch(fresh);
}

MatchMetrics? metricsFromMatch(Match m) {
  try {
    return MatchMetrics.fromJson(
        Map<String, dynamic>.from(jsonDecode(m.metricsJson) as Map));
  } catch (_) {
    return null;
  }
}

/// Persisted half split for [match], falling back to a no-gap midpoint.
SplitConfig splitForMatch(Match match, double maxT) {
  if (match.halfSplitJson != null) {
    try {
      return SplitConfig.fromJson(
          Map<String, dynamic>.from(jsonDecode(match.halfSplitJson!) as Map));
    } catch (_) {
      // Fall through to the default split.
    }
  }
  return SplitConfig.noGap(maxT);
}

/// Loads parsed points + KDE grid cache for a match.
Future<TrackCache?> loadCache(HavfcRepository repo, String matchId) =>
    repo.store.loadTrackCache(matchId);
