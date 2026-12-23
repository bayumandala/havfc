import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/remote/garmin_personal_service.dart';
import '../data/repository.dart';
import '../domain/models/garmin_sync.dart';
import '../features/import_match/import_service.dart';
import 'core_providers.dart';
import 'settings_provider.dart';

final garminPersonalServiceProvider = Provider<GarminPersonalService>(
  (ref) => GarminPersonalService(),
);

final garminSyncProvider =
    NotifierProvider<GarminSyncNotifier, GarminSyncState>(
      GarminSyncNotifier.new,
    );

class GarminSyncNotifier extends Notifier<GarminSyncState> {
  static const apiKeyPrefKey = 'garmin_personal_api_key';
  static const _defaultPageSize = 30;

  bool _busy = false;

  SharedPreferences get _prefs => ref.read(sharedPreferencesProvider);
  GarminPersonalService get _service => ref.read(garminPersonalServiceProvider);
  HavfcRepository get _repo => ref.read(repositoryProvider);

  String? get _storedKey {
    final raw = _prefs.getString(apiKeyPrefKey)?.trim();
    return (raw == null || raw.isEmpty) ? null : raw;
  }

  @override
  GarminSyncState build() {
    final hasKey = _storedKey != null;
    return GarminSyncState(
      status: hasKey ? GarminSyncStatus.idle : GarminSyncStatus.disconnected,
      hasApiKey: hasKey,
    );
  }

  Future<bool> connect(String apiKey) async {
    if (_busy) return false;
    final trimmed = apiKey.trim();
    if (trimmed.isEmpty) {
      state = state.copyWith(
        status: GarminSyncStatus.error,
        error: GarminSyncError.invalidKey,
      );
      return false;
    }
    _busy = true;
    state = state.copyWith(
      status: GarminSyncStatus.loadingList,
      error: null,
      lastImportedCount: null,
      lastFailedCount: null,
    );
    try {
      await _service.exchangeToken(trimmed);
      await _prefs.setString(apiKeyPrefKey, trimmed);
      final items = await _fetchPage(
        trimmed,
        start: 0,
        limit: _defaultPageSize,
      );
      if (!ref.mounted) return true;
      state = GarminSyncState(
        status: GarminSyncStatus.idle,
        hasApiKey: true,
        activities: items,
        hasMore: items.length >= _defaultPageSize,
      );
      return true;
    } on GarminSyncException catch (e) {
      if (!ref.mounted) return false;
      final hasKey = _storedKey != null;
      state = state.copyWith(
        status: GarminSyncStatus.error,
        hasApiKey: hasKey,
        error: e.code,
      );
      return false;
    } catch (_) {
      if (!ref.mounted) return false;
      final hasKey = _storedKey != null;
      state = state.copyWith(
        status: GarminSyncStatus.error,
        hasApiKey: hasKey,
        error: GarminSyncError.networkFailed,
      );
      return false;
    } finally {
      _busy = false;
    }
  }

  Future<void> disconnect() async {
    if (_busy) return;
    _service.clearToken();
    await _prefs.remove(apiKeyPrefKey);
    if (!ref.mounted) return;
    state = const GarminSyncState(
      status: GarminSyncStatus.disconnected,
      hasApiKey: false,
    );
  }

  Future<void> refreshActivities({int limit = _defaultPageSize}) async {
    if (_busy) return;
    final key = _storedKey;
    if (key == null) {
      state = const GarminSyncState(
        status: GarminSyncStatus.disconnected,
        hasApiKey: false,
      );
      return;
    }
    _busy = true;
    state = state.copyWith(
      status: GarminSyncStatus.loadingList,
      error: null,
      lastImportedCount: null,
      lastFailedCount: null,
    );
    try {
      final items = await _fetchPage(key, start: 0, limit: limit);
      if (!ref.mounted) return;
      final selectableIds = {
        for (final item in items)
          if (!item.alreadyImported) item.activityId,
      };
      state = state.copyWith(
        status: GarminSyncStatus.idle,
        hasApiKey: true,
        activities: items,
        selectedIds: state.selectedIds.intersection(selectableIds),
        hasMore: items.length >= limit,
        error: null,
      );
    } on GarminSyncException catch (e) {
      if (!ref.mounted) return;
      state = state.copyWith(status: GarminSyncStatus.error, error: e.code);
    } catch (_) {
      if (!ref.mounted) return;
      state = state.copyWith(
        status: GarminSyncStatus.error,
        error: GarminSyncError.networkFailed,
      );
    } finally {
      _busy = false;
    }
  }

  Future<void> loadMore({int limit = _defaultPageSize}) async {
    if (_busy || !state.hasMore) return;
    final key = _storedKey;
    if (key == null) return;
    _busy = true;
    state = state.copyWith(status: GarminSyncStatus.loadingList, error: null);
    try {
      final page = await _fetchPage(
        key,
        start: state.activities.length,
        limit: limit,
      );
      if (!ref.mounted) return;
      final existingIds = {for (final a in state.activities) a.activityId};
      final merged = [
        ...state.activities,
        for (final item in page)
          if (existingIds.add(item.activityId)) item,
      ];
      state = state.copyWith(
        status: GarminSyncStatus.idle,
        activities: merged,
        hasMore: page.length >= limit,
        error: null,
      );
    } on GarminSyncException catch (e) {
      if (!ref.mounted) return;
      state = state.copyWith(status: GarminSyncStatus.error, error: e.code);
    } catch (_) {
      if (!ref.mounted) return;
      state = state.copyWith(
        status: GarminSyncStatus.error,
        error: GarminSyncError.networkFailed,
      );
    } finally {
      _busy = false;
    }
  }

  void toggleSelection(String activityId) {
    if (_busy) return;
    final match = state.activities.where((a) => a.activityId == activityId);
    if (match.isEmpty || match.first.alreadyImported) return;
    final next = Set<String>.from(state.selectedIds);
    if (!next.remove(activityId)) next.add(activityId);
    state = state.copyWith(selectedIds: next);
  }

  Future<void> importSelected() async {
    if (_busy || state.selectedIds.isEmpty) return;
    final key = _storedKey;
    if (key == null) return;
    final targets = state.activities
        .where(
          (a) => !a.alreadyImported && state.selectedIds.contains(a.activityId),
        )
        .toList();
    if (targets.isEmpty) return;

    _busy = true;
    state = state.copyWith(
      status: GarminSyncStatus.importing,
      importDone: 0,
      importTotal: targets.length,
      lastImportedCount: null,
      lastFailedCount: null,
      error: null,
    );

    final pipeline = MatchPipeline(_repo);
    final analytics = ref.read(settingsProvider).analytics;
    var imported = 0;
    var failed = 0;
    GarminSyncError? lastError;

    try {
      for (var i = 0; i < targets.length; i++) {
        final activity = targets[i];
        try {
          final fitBytes = await _service.downloadActivityFit(
            key,
            activity.activityId,
          );
          final processed = await pipeline.process(
            fitBytes,
            'garmin_${activity.activityId}.fit',
            config: analytics,
          );
          await pipeline.save(
            processed,
            MatchFormData(title: activity.name),
            userId: _repo.activeUserId,
            externalId: activity.externalId,
          );
          imported++;
        } on GarminSyncException catch (e) {
          failed++;
          lastError = e.code;
        } catch (_) {
          failed++;
          lastError = GarminSyncError.parseFailed;
        }
        if (!ref.mounted) return;
        state = state.copyWith(importDone: i + 1);
      }

      final importedExternalIds = await _repo.importedExternalIds();
      if (!ref.mounted) return;
      final updatedActivities = [
        for (final item in state.activities)
          item.copyWith(
            alreadyImported: importedExternalIds.contains(item.externalId),
          ),
      ];
      final remainingSelected = {
        for (final item in updatedActivities)
          if (!item.alreadyImported &&
              state.selectedIds.contains(item.activityId))
            item.activityId,
      };
      state = state.copyWith(
        status: imported == 0 && failed > 0
            ? GarminSyncStatus.error
            : GarminSyncStatus.idle,
        activities: updatedActivities,
        selectedIds: remainingSelected,
        importDone: 0,
        importTotal: 0,
        lastImportedCount: imported,
        lastFailedCount: failed,
        error: imported == 0 && failed > 0 ? lastError : null,
      );
    } finally {
      _busy = false;
    }
  }

  Future<void> openGarminKeyPage() async {
    try {
      await _service.openKeyPage();
    } on GarminSyncException catch (e) {
      if (ref.mounted) {
        state = state.copyWith(error: e.code);
      }
    }
  }

  Future<List<GarminActivitySummary>> _fetchPage(
    String apiKey, {
    required int start,
    required int limit,
  }) async {
    final fetched = await _service.fetchActivities(
      apiKey,
      start: start,
      limit: limit,
    );
    final importedIds = await _repo.importedExternalIds();
    return [
      for (final item in fetched)
        item.copyWith(alreadyImported: importedIds.contains(item.externalId)),
    ];
  }
}
