enum IntervalsSyncStatus { disconnected, idle, loadingList, importing, error }

enum IntervalsSyncError {
  invalidKey,
  networkFailed,
  rateLimited,
  emptyFile,
  parseFailed,
  browserUnavailable,
}

class IntervalsSyncException implements Exception {
  const IntervalsSyncException(this.code);

  final IntervalsSyncError code;

  @override
  String toString() => 'IntervalsSyncException($code)';
}

class IntervalsActivitySummary {
  const IntervalsActivitySummary({
    required this.activityId,
    required this.name,
    required this.sportType,
    required this.startTimeUtc,
    required this.durationSec,
    required this.distanceM,
    this.avgHr,
    this.source,
    this.alreadyImported = false,
    this.apiRestricted = false,
  });

  final String activityId;
  final String name;
  final String sportType;
  final DateTime startTimeUtc;
  final int durationSec;
  final double distanceM;
  final int? avgHr;
  final String? source;
  final bool alreadyImported;
  final bool apiRestricted;

  String get externalId => 'intervals:$activityId';

  bool get selectable => !alreadyImported && !apiRestricted;

  String? get sourceLabel {
    final s = source?.trim().toUpperCase();
    if (s == null || s.isEmpty) return null;
    return switch (s) {
      'HUAWEI' => 'Huawei',
      'GARMIN_CONNECT' => 'Garmin',
      'STRAVA' => 'Strava',
      'COROS' => 'Coros',
      'SUUNTO' => 'Suunto',
      'POLAR' => 'Polar',
      'WAHOO' => 'Wahoo',
      'OAUTH_CLIENT' => 'App',
      'UPLOAD' => 'Upload',
      _ => s,
    };
  }

  IntervalsActivitySummary copyWith({bool? alreadyImported}) =>
      IntervalsActivitySummary(
        activityId: activityId,
        name: name,
        sportType: sportType,
        startTimeUtc: startTimeUtc,
        durationSec: durationSec,
        distanceM: distanceM,
        avgHr: avgHr,
        source: source,
        alreadyImported: alreadyImported ?? this.alreadyImported,
        apiRestricted: apiRestricted,
      );

  static IntervalsActivitySummary? fromJson(
    Map<String, dynamic> json, {
    bool alreadyImported = false,
  }) {
    final rawId = json['id']?.toString().trim();
    if (rawId == null || rawId.isEmpty) return null;

    final rawSource = json['source']?.toString().trim();
    final normalizedSource = (rawSource == null || rawSource.isEmpty)
        ? null
        : rawSource.toUpperCase();
    final note = json['_note']?.toString().toLowerCase() ?? '';
    final apiRestricted =
        normalizedSource == 'STRAVA' || note.contains('strava');

    final rawName = json['name']?.toString().trim() ?? '';
    final rawDate = json['start_date'] ?? json['start_date_local'];
    // Skip empty Strava placeholder stubs that carry no metadata.
    if (apiRestricted && rawName.isEmpty && rawDate == null) return null;

    final name = rawName.isEmpty ? 'Aktivitas Intervals.icu' : rawName;
    final rawType = json['type']?.toString().trim() ?? '';
    final sportType = rawType.isEmpty ? 'Workout' : rawType;
    final startTimeUtc = _parseIsoTime(rawDate);

    final durationRaw =
        (json['moving_time'] as num?) ?? (json['elapsed_time'] as num?);
    final durationSec = durationRaw?.round() ?? 0;
    final distanceM = (json['distance'] as num?)?.toDouble() ?? 0;
    final avgHr = (json['average_heartrate'] as num?)?.round();

    return IntervalsActivitySummary(
      activityId: rawId,
      name: name,
      sportType: sportType,
      startTimeUtc: startTimeUtc,
      durationSec: durationSec < 0 ? 0 : durationSec,
      distanceM: distanceM < 0 ? 0 : distanceM,
      avgHr: avgHr,
      source: normalizedSource,
      alreadyImported: alreadyImported,
      apiRestricted: apiRestricted,
    );
  }

  static DateTime _parseIsoTime(Object? raw) {
    if (raw is String && raw.trim().isNotEmpty) {
      final cleaned = raw.trim().replaceFirst(' ', 'T');
      final hasZone =
          cleaned.endsWith('Z') ||
          RegExp(r'[+-]\d{2}:?\d{2}$').hasMatch(cleaned);
      final parsed = DateTime.tryParse(hasZone ? cleaned : '${cleaned}Z');
      if (parsed != null) return parsed.toUtc();
    }
    return DateTime.now().toUtc();
  }
}

class IntervalsSyncState {
  const IntervalsSyncState({
    this.status = IntervalsSyncStatus.disconnected,
    this.hasApiKey = false,
    this.activities = const [],
    this.selectedIds = const {},
    this.hasMore = false,
    this.oldestLoadedDateUtc,
    this.importDone = 0,
    this.importTotal = 0,
    this.lastImportedCount,
    this.lastFailedCount,
    this.error,
  });

  final IntervalsSyncStatus status;
  final bool hasApiKey;
  final List<IntervalsActivitySummary> activities;
  final Set<String> selectedIds;
  final bool hasMore;
  final DateTime? oldestLoadedDateUtc;
  final int importDone;
  final int importTotal;
  final int? lastImportedCount;
  final int? lastFailedCount;
  final IntervalsSyncError? error;

  static const _unset = Object();

  IntervalsSyncState copyWith({
    IntervalsSyncStatus? status,
    bool? hasApiKey,
    List<IntervalsActivitySummary>? activities,
    Set<String>? selectedIds,
    bool? hasMore,
    Object? oldestLoadedDateUtc = _unset,
    int? importDone,
    int? importTotal,
    Object? lastImportedCount = _unset,
    Object? lastFailedCount = _unset,
    Object? error = _unset,
  }) => IntervalsSyncState(
    status: status ?? this.status,
    hasApiKey: hasApiKey ?? this.hasApiKey,
    activities: activities ?? this.activities,
    selectedIds: selectedIds ?? this.selectedIds,
    hasMore: hasMore ?? this.hasMore,
    oldestLoadedDateUtc: identical(oldestLoadedDateUtc, _unset)
        ? this.oldestLoadedDateUtc
        : oldestLoadedDateUtc as DateTime?,
    importDone: importDone ?? this.importDone,
    importTotal: importTotal ?? this.importTotal,
    lastImportedCount: identical(lastImportedCount, _unset)
        ? this.lastImportedCount
        : lastImportedCount as int?,
    lastFailedCount: identical(lastFailedCount, _unset)
        ? this.lastFailedCount
        : lastFailedCount as int?,
    error: identical(error, _unset) ? this.error : error as IntervalsSyncError?,
  );
}
