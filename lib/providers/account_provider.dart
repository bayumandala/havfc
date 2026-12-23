import 'dart:async';

import 'package:drift/drift.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show User;

import '../data/local/database.dart';
import '../data/remote/supabase_service.dart';
import '../data/repository.dart';
import '../domain/models/account_state.dart';
import 'core_providers.dart';
import 'garmin_sync_provider.dart';
import 'intervals_sync_provider.dart';
import 'sync_provider.dart';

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
      if (key == 'last_sync_at' ||
          key.startsWith('last_sync_at:') ||
          key == GarminSyncNotifier.apiKeyPrefKey ||
          key == IntervalsSyncNotifier.apiKeyPrefKey) {
        if (!await _prefs.remove(key)) {
          throw const AccountFailure(AccountFailureCode.logout);
        }
      }
    }
    ref.read(garminPersonalServiceProvider).clearToken();
    ref.invalidate(garminSyncProvider);
    ref.invalidate(intervalsSyncProvider);
    if (!await _prefs.remove(_logoutKey)) {
      throw const AccountFailure(AccountFailureCode.logout);
    }
    _switchAccount('local');
    _repo.accountCleanupPending = false;
  }
}
