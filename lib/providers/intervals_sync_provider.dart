import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/remote/intervals_service.dart';
import '../data/repository.dart';
import '../domain/models/intervals_sync.dart';
import '../features/import_match/import_service.dart';
import 'core_providers.dart';
import 'settings_provider.dart';

final intervalsServiceProvider = Provider<IntervalsService>(
  (ref) => IntervalsService(),
);

final intervalsSyncProvider =
    NotifierProvider<IntervalsSyncNotifier, IntervalsSyncState>(
      IntervalsSyncNotifier.new,
    );

class IntervalsSyncNotifier extends Notifier<IntervalsSyncState> {
  static const apiKeyPrefKey = 'intervals_personal_api_key';
  static const windowDays = 90;
  static const maxLookbackDays = 1095;

  bool _busy = false;

  SharedPreferences get _prefs => ref.read(sharedPreferencesProvider);
  IntervalsService get _service => ref.read(intervalsServiceProvider);
  HavfcRepository get _repo => ref.read(repositoryProvider);

  DateTime get _nowUtc => DateTime.now().toUtc();

  String? get _storedKey {
    final raw = _prefs.getString(apiKeyPrefKey)?.trim();
    return (raw == null || raw.isEmpty) ? null : raw;
  }

  @override
  IntervalsSyncState build() {
    final hasKey = _storedKey != null;
    return IntervalsSyncState(
      status: hasKey
          ? IntervalsSyncStatus.idle
          : IntervalsSyncStatus.disconnected,
      hasApiKey: hasKey,
    );
  }

  Future<bool> connect(String apiKey) async {
    if (_busy) return false;
    final trimmed = apiKey.trim();
    if (trimmed.isEmpty) {
      state = state.copyWith(
        status: IntervalsSyncStatus.error,
        error: IntervalsSyncError.invalidKey,
      );
      return false;
    }
    _busy = true;
    state = state.copyWith(
      status: IntervalsSyncStatus.loadingList,
      error: null,
      lastImportedCount: null,
      lastFailedCount: null,
    );
    try {
      await _service.validateKey(trimmed);
      await _prefs.setString(apiKeyPrefKey, trimmed);
      final newest = _nowUtc;
      final oldest = newest.subtract(const Duration(days: windowDays));
      final items = await _fetchWindow(
        trimmed,
        oldestUtc: oldest,
        newestUtc: newest,
      );
      if (!ref.mounted) return true;
      state = IntervalsSyncState(
        status: IntervalsSyncStatus.idle,
        hasApiKey: true,
        activities: items,
        hasMore: _canLoadOlder(oldest, newest),
        oldestLoadedDateUtc: oldest,
      );
      return true;
    } on IntervalsSyncException catch (e) {
      if (!ref.mounted) return false;
      final hasKey = _storedKey != null;
      state = state.copyWith(
        status: IntervalsSyncStatus.error,
        hasApiKey: hasKey,
        error: e.code,
      );
      return false;
    } catch (_) {
      if (!ref.mounted) return false;
      final hasKey = _storedKey != null;
      state = state.copyWith(
        status: IntervalsSyncStatus.error,
        hasApiKey: hasKey,
        error: IntervalsSyncError.networkFailed,
      );
      return false;
    } finally {
      _busy = false;
    }
  }

  Future<void> disconnect() async {
    if (_busy) return;
    await _prefs.remove(apiKeyPrefKey);
    if (!ref.mounted) return;
    state = const IntervalsSyncState(
      status: IntervalsSyncStatus.disconnected,
      hasApiKey: false,
    );
  }

  Future<void> refreshActivities() async {
    if (_busy) return;
    final key = _storedKey;
    if (key == null) {
      state = const IntervalsSyncState(
        status: IntervalsSyncStatus.disconnected,
        hasApiKey: false,
      );
      return;
    }
    _busy = true;
    state = state.copyWith(
      status: IntervalsSyncStatus.loadingList,
      error: null,
      lastImportedCount: null,
      lastFailedCount: null,
    );
    try {
      final newest = _nowUtc;
      final oldest = newest.subtract(const Duration(days: windowDays));
      final items = await _fetchWindow(
        key,
        oldestUtc: oldest,
        newestUtc: newest,
      );
      if (!ref.mounted) return;
      final selectableIds = {
        for (final item in items)
          if (item.selectable) item.activityId,
      };
      state = state.copyWith(
        status: IntervalsSyncStatus.idle,
        hasApiKey: true,
        activities: items,
        selectedIds: state.selectedIds.intersection(selectableIds),
        hasMore: _canLoadOlder(oldest, newest),
        oldestLoadedDateUtc: oldest,
        error: null,
      );
    } on IntervalsSyncException catch (e) {
      if (!ref.mounted) return;
      state = state.copyWith(status: IntervalsSyncStatus.error, error: e.code);
    } catch (_) {
      if (!ref.mounted) return;
      state = state.copyWith(
        status: IntervalsSyncStatus.error,
        error: IntervalsSyncError.networkFailed,
      );
    } finally {
      _busy = false;
    }
  }

  Future<void> loadMore() async {
    if (_busy || !state.hasMore) return;
    final key = _storedKey;
    if (key == null) return;
    final now = _nowUtc;
    final previousOldest =
        state.oldestLoadedDateUtc ??
        now.subtract(const Duration(days: windowDays));
    final newest = previousOldest.subtract(const Duration(days: 1));
    final minOldest = now.subtract(const Duration(days: maxLookbackDays));
    final rawOldest = newest.subtract(const Duration(days: windowDays));
    final oldest = rawOldest.isBefore(minOldest) ? minOldest : rawOldest;
    if (!oldest.isBefore(newest)) {
      state = state.copyWith(hasMore: false);
      return;
    }

    _busy = true;
    state = state.copyWith(
      status: IntervalsSyncStatus.loadingList,
      error: null,
    );
    try {
      final page = await _fetchWindow(
        key,
        oldestUtc: oldest,
        newestUtc: newest,
      );
      if (!ref.mounted) return;
      final existingIds = {for (final a in state.activities) a.activityId};
      final merged = [
        ...state.activities,
        for (final item in page)
          if (existingIds.add(item.activityId)) item,
      ]..sort((a, b) => b.startTimeUtc.compareTo(a.startTimeUtc));
      state = state.copyWith(
        status: IntervalsSyncStatus.idle,
        activities: merged,
        hasMore: _canLoadOlder(oldest, now),
        oldestLoadedDateUtc: oldest,
        error: null,
      );
    } on IntervalsSyncException catch (e) {
      if (!ref.mounted) return;
      state = state.copyWith(status: IntervalsSyncStatus.error, error: e.code);
    } catch (_) {
      if (!ref.mounted) return;
      state = state.copyWith(
        status: IntervalsSyncStatus.error,
        error: IntervalsSyncError.networkFailed,
      );
    } finally {
      _busy = false;
    }
  }

  void toggleSelection(String activityId) {
    if (_busy) return;
    final match = state.activities.where((a) => a.activityId == activityId);
    if (match.isEmpty || !match.first.selectable) return;
    final next = Set<String>.from(state.selectedIds);
    if (!next.remove(activityId)) next.add(activityId);
    state = state.copyWith(selectedIds: next);
  }

  Future<void> importSelected() async {
    if (_busy || state.selectedIds.isEmpty) return;
    final key = _storedKey;
    if (key == null) return;
    final targets = state.activities
        .where((a) => a.selectable && state.selectedIds.contains(a.activityId))
        .toList();
    if (targets.isEmpty) return;

    _busy = true;
    state = state.copyWith(
      status: IntervalsSyncStatus.importing,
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
    IntervalsSyncError? lastError;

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
            'intervals_${activity.activityId}.fit',
            config: analytics,
          );
          await pipeline.save(
            processed,
            MatchFormData(title: activity.name),
            userId: _repo.activeUserId,
            externalId: activity.externalId,
          );
          imported++;
        } on IntervalsSyncException catch (e) {
          failed++;
          lastError = e.code;
        } catch (_) {
          failed++;
          lastError = IntervalsSyncError.parseFailed;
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
          if (item.selectable && state.selectedIds.contains(item.activityId))
            item.activityId,
      };
      state = state.copyWith(
        status: imported == 0 && failed > 0
            ? IntervalsSyncStatus.error
            : IntervalsSyncStatus.idle,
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

  Future<void> openIntervalsSettingsPage() async {
    try {
      await _service.openSettingsPage();
    } on IntervalsSyncException catch (e) {
      if (ref.mounted) {
        state = state.copyWith(error: e.code);
      }
    }
  }

  bool _canLoadOlder(DateTime oldest, DateTime now) =>
      now.difference(oldest).inDays < maxLookbackDays;

  Future<List<IntervalsActivitySummary>> _fetchWindow(
    String apiKey, {
    required DateTime oldestUtc,
    required DateTime newestUtc,
  }) async {
    final fetched = await _service.fetchActivities(
      apiKey,
      oldestUtc: oldestUtc,
      newestUtc: newestUtc,
    );
    final importedIds = await _repo.importedExternalIds();
    return [
      for (final item in fetched)
        item.copyWith(alreadyImported: importedIds.contains(item.externalId)),
    ];
  }
}
