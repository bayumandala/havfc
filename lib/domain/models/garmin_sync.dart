enum GarminSyncStatus { disconnected, idle, loadingList, importing, error }

enum GarminSyncError {
  invalidKey,
  networkFailed,
  rateLimited,
  emptyArchive,
  parseFailed,
  browserUnavailable,
}

class GarminSyncException implements Exception {
  const GarminSyncException(this.code);

  final GarminSyncError code;

  @override
  String toString() => 'GarminSyncException($code)';
}

class GarminActivitySummary {
  const GarminActivitySummary({
    required this.activityId,
    required this.name,
    required this.sportType,
    required this.startTimeUtc,
    required this.durationSec,
    required this.distanceM,
    this.avgHr,
    this.alreadyImported = false,
  });

  final String activityId;
  final String name;
  final String sportType;
  final DateTime startTimeUtc;
  final int durationSec;
  final double distanceM;
  final int? avgHr;
  final bool alreadyImported;

  String get externalId => 'garmin:$activityId';

  bool get isFootball {
    final normalized = sportType.toLowerCase();
    return normalized.contains('soccer') || normalized.contains('football');
  }

  GarminActivitySummary copyWith({bool? alreadyImported}) =>
      GarminActivitySummary(
        activityId: activityId,
        name: name,
        sportType: sportType,
        startTimeUtc: startTimeUtc,
        durationSec: durationSec,
        distanceM: distanceM,
        avgHr: avgHr,
        alreadyImported: alreadyImported ?? this.alreadyImported,
      );

  static GarminActivitySummary? fromJson(
    Map<String, dynamic> json, {
    bool alreadyImported = false,
  }) {
    final rawId = json['activityId'] ?? json['id'];
    final activityId = rawId?.toString().trim();
    if (activityId == null || activityId.isEmpty) return null;

    final rawName =
        (json['activityName'] ?? json['name'])?.toString().trim() ?? '';
    final name = rawName.isEmpty ? 'Aktivitas Garmin' : rawName;

    final activityType = json['activityType'];
    final sportType =
        (activityType is Map ? activityType['typeKey'] : null)
            ?.toString()
            .trim() ??
        json['sportType']?.toString().trim() ??
        'other';

    final startTimeUtc = _parseGarminTime(
      json['startTimeGMT'] ?? json['startTimeLocal'],
      json['beginTimestamp'],
    );

    final durationSec = (json['duration'] as num?)?.round() ?? 0;
    final distanceM = (json['distance'] as num?)?.toDouble() ?? 0;
    final avgHr = (json['averageHR'] as num?)?.round();

    return GarminActivitySummary(
      activityId: activityId,
      name: name,
      sportType: sportType.isEmpty ? 'other' : sportType,
      startTimeUtc: startTimeUtc,
      durationSec: durationSec < 0 ? 0 : durationSec,
      distanceM: distanceM < 0 ? 0 : distanceM,
      avgHr: avgHr,
      alreadyImported: alreadyImported,
    );
  }

  static DateTime _parseGarminTime(Object? rawString, Object? beginTimestamp) {
    if (rawString is String && rawString.trim().isNotEmpty) {
      final cleaned = rawString.trim().replaceFirst(' ', 'T');
      final hasZone =
          cleaned.endsWith('Z') ||
          RegExp(r'[+-]\d{2}:?\d{2}$').hasMatch(cleaned);
      final parsed = DateTime.tryParse(hasZone ? cleaned : '${cleaned}Z');
      if (parsed != null) return parsed.toUtc();
    }
    if (beginTimestamp is num) {
      return DateTime.fromMillisecondsSinceEpoch(
        beginTimestamp.round(),
        isUtc: true,
      );
    }
    return DateTime.now().toUtc();
  }
}

class GarminSyncState {
  const GarminSyncState({
    this.status = GarminSyncStatus.disconnected,
    this.hasApiKey = false,
    this.activities = const [],
    this.selectedIds = const {},
    this.hasMore = false,
    this.importDone = 0,
    this.importTotal = 0,
    this.lastImportedCount,
    this.lastFailedCount,
    this.error,
  });

  final GarminSyncStatus status;
  final bool hasApiKey;
  final List<GarminActivitySummary> activities;
  final Set<String> selectedIds;
  final bool hasMore;
  final int importDone;
  final int importTotal;
  final int? lastImportedCount;
  final int? lastFailedCount;
  final GarminSyncError? error;

  static const _unset = Object();

  GarminSyncState copyWith({
    GarminSyncStatus? status,
    bool? hasApiKey,
    List<GarminActivitySummary>? activities,
    Set<String>? selectedIds,
    bool? hasMore,
    int? importDone,
    int? importTotal,
    Object? lastImportedCount = _unset,
    Object? lastFailedCount = _unset,
    Object? error = _unset,
  }) {
    return GarminSyncState(
      status: status ?? this.status,
      hasApiKey: hasApiKey ?? this.hasApiKey,
      activities: activities ?? this.activities,
      selectedIds: selectedIds ?? this.selectedIds,
      hasMore: hasMore ?? this.hasMore,
      importDone: importDone ?? this.importDone,
      importTotal: importTotal ?? this.importTotal,
      lastImportedCount: identical(lastImportedCount, _unset)
          ? this.lastImportedCount
          : lastImportedCount as int?,
      lastFailedCount: identical(lastFailedCount, _unset)
          ? this.lastFailedCount
          : lastFailedCount as int?,
      error: identical(error, _unset) ? this.error : error as GarminSyncError?,
    );
  }
}
