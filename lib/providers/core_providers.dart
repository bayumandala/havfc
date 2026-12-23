import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/local/database.dart';
import '../data/local/match_store.dart';
import '../data/remote/supabase_service.dart';
import '../data/repository.dart';
import 'sync_provider.dart';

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
