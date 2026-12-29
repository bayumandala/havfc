import 'dart:async';
import 'dart:convert';
import 'dart:isolate';

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../core/constants/defaults.dart';
import '../domain/models/match_metrics.dart';
import '../domain/models/attack_direction.dart';
import '../domain/models/track_point.dart';
import '../domain/services/analytics_engine.dart';
import '../domain/services/pitch_calibrator.dart';
import '../domain/services/signal_processor.dart';
import 'local/database.dart';
import 'local/match_store.dart';
import 'parsers/telemetry_parser.dart';
import 'remote/supabase_service.dart';

const _uuid = Uuid();

extension MatchResult on Match {
  bool get hasScore {
    if (scoreFor > 0 || scoreAgainst > 0) return true;
    return _metricsMap(metricsJson)['scoreRecorded'] == true;
  }

  String get result => !hasScore
      ? 'Tanpa skor'
      : scoreFor > scoreAgainst
      ? 'Menang'
      : scoreFor < scoreAgainst
      ? 'Kalah'
      : 'Seri';
  String get scoreLabel => hasScore ? '$scoreFor – $scoreAgainst' : '—';
}

Map<String, dynamic> _metricsMap(String raw) {
  try {
    final decoded = jsonDecode(raw);
    if (decoded is Map<String, dynamic>) return decoded;
  } on FormatException {
    // A legacy match may have no readable telemetry.
  }
  return {};
}

class MatchFormData {
  final String title;
  final String position;
  final bool scoreRecorded;
  final int scoreFor;
  final int scoreAgainst;
  final int goals;
  final int assists;
  final double? rating;
  final String notes;
  final AttackDirection attackDirection;

  const MatchFormData({
    required this.title,
    this.position = '',
    this.scoreRecorded = false,
    this.scoreFor = 0,
    this.scoreAgainst = 0,
    this.goals = 0,
    this.assists = 0,
    this.rating,
    this.notes = '',
    this.attackDirection = AttackDirection.right,
  });
}

class HavfcRepository {
  final AppDatabase db;
  final MatchStore store;

  final SupabaseService? remote;
  final void Function()? onChanged;
  String activeUserId = 'local';
  bool accountCleanupPending = false;
  DateTime? _lastEdit;
  Future<void> _localWork = Future.value();

  HavfcRepository(this.db, this.store, {this.remote, this.onChanged}) {
    store.trackCacheLoader = _loadTrackCache;
  }

  String newEditTimestamp() {
    final now = DateTime.now().toUtc();
    final last = _lastEdit;
    final stamp = last != null && !now.isAfter(last)
        ? last.add(const Duration(microseconds: 1))
        : now;
    _lastEdit = stamp;
    return stamp.toIso8601String();
  }

  Future<T> exclusive<T>(Future<T> Function() work) {
    final result = _localWork.then((_) => work());
    _localWork = result.then<void>(
      (_) {},
      onError: (Object _, StackTrace _) {},
    );
    return result;
  }

  Future<T> _mutate<T>(Future<T> Function() work) {
    final userId = activeUserId;
    return exclusive(() async {
      if (accountCleanupPending || activeUserId != userId) {
        throw StateError('Akun aktif berubah.');
      }
      final result = await work();
      onChanged?.call();
      return result;
    });
  }

  Future<Venue?> venueById(String id) {
    return (db.select(db.venues)..where(
          (t) =>
              t.id.equals(id) &
              t.userId.equals(activeUserId) &
              t.deletedAt.isNull(),
        ))
        .getSingleOrNull();
  }

  Future<TrackCache?> _loadTrackCache(String id) async {
    final match = await matchById(id);
    if (match == null) return null;
    final local = await exclusive(() async {
      if (await matchById(id) != match) return null;
      return store.readTrackCache(id);
    });
    if (local != null) return local;

    final path = match.rawFilePath;
    if (path == null) return null;
    var bytes = await exclusive(() async {
      if (await matchById(id) != match) return null;
      return store.loadRaw(path);
    });
    final service = remote;
    if (bytes == null && service?.currentUser?.id == match.userId) {
      final object = matchStoragePath(match.userId, id, path);
      try {
        final gzip = await service!
            .downloadStorage('fit-files', object)
            .timeout(const Duration(seconds: 15));
        if (gzip == null) return null;
        bytes = await exclusive(() async {
          if (await matchById(id) != match) return null;
          return store.writeGzipAt(path, gzip);
        });
      } catch (_) {
        return null;
      }
    }
    if (bytes == null) return null;
    return exclusive(() async {
      if (await matchById(id) != match) return null;
      return _rebuildTrackCache(match, path, bytes!);
    });
  }

  Future<TrackCache?> _rebuildTrackCache(
    Match match,
    String path,
    Uint8List raw,
  ) async {
    final fileName = path.substring(0, path.length - 3);
    var points = await Isolate.run(() {
      final parsed = parseTelemetrySync(fileName, raw);
      return SignalProcessor.clean(parsed.samples);
    });
    final venueId = match.venueId;
    if (venueId != null) {
      final venue = await venueById(venueId);
      if (venue != null) {
        final transform = PitchCalibrator.homographyFor(
          VenueCorners.fromVenue(venue).corners,
        );
        if (transform != null) {
          points = PitchCalibrator.project(points, transform);
        }
      }
    }
    return store.saveTrackCache(match.id, points);
  }

  // ---------- Venues ----------

  Stream<List<Venue>> watchVenues() {
    return (db.select(db.venues)
          ..where((t) => t.deletedAt.isNull() & t.userId.equals(activeUserId))
          ..orderBy([(t) => OrderingTerm.desc(t.updatedAt)]))
        .watch();
  }

  Future<List<Venue>> allVenues() {
    return (db.select(db.venues)
          ..where((t) => t.deletedAt.isNull() & t.userId.equals(activeUserId)))
        .get();
  }

  Future<String> saveVenue({
    String? id,
    required String name,
    required String format,
    required double lengthM,
    required double widthM,
    required VenueCorners corners,
    String userId = 'local',
  }) => _mutate(() async {
    if (userId != 'local' && userId != activeUserId) {
      throw StateError('Akun aktif berubah.');
    }
    if (id != null && await venueById(id) == null) {
      throw StateError('Venue tidak tersedia.');
    }
    final venueId = id ?? _uuid.v4();
    var lat = 0.0, lon = 0.0;
    for (final c in corners.corners) {
      lat += c[0];
      lon += c[1];
    }
    final n = corners.corners.isEmpty ? 1 : corners.corners.length;
    await db
        .into(db.venues)
        .insertOnConflictUpdate(
          VenuesCompanion(
            id: Value(venueId),
            userId: Value(activeUserId),
            name: Value(name),
            format: Value(format),
            lengthM: Value(lengthM),
            widthM: Value(widthM),
            cornersJson: Value(corners.toJson()),
            centerLat: Value(lat / n),
            centerLon: Value(lon / n),
            updatedAt: Value(DateTime.now().toUtc()),
            editTimestamp: Value(newEditTimestamp()),
            deletedAt: const Value(null),
            syncStatus: const Value("pending_upload"),
          ),
        );
    return venueId;
  });

  Future<void> deleteVenue(String id) => _mutate(() async {
    await (db.update(db.venues)..where(
          (t) =>
              t.id.equals(id) &
              t.userId.equals(activeUserId) &
              t.deletedAt.isNull(),
        ))
        .write(
          VenuesCompanion(
            deletedAt: Value(DateTime.now().toUtc()),
            syncStatus: const Value("pending_delete"),
            updatedAt: Value(DateTime.now().toUtc()),
            editTimestamp: Value(newEditTimestamp()),
          ),
        );
  });

  // ---------- Matches ----------

  Stream<List<Match>> watchMatches() {
    return (db.select(db.matches)
          ..where((t) => t.deletedAt.isNull() & t.userId.equals(activeUserId))
          ..orderBy([(t) => OrderingTerm.desc(t.playedAt)]))
        .watch();
  }

  Future<List<Match>> allMatches() {
    return (db.select(db.matches)
          ..where((t) => t.deletedAt.isNull() & t.userId.equals(activeUserId)))
        .get();
  }

  Future<Match?> matchById(String id) {
    return (db.select(db.matches)..where(
          (t) =>
              t.id.equals(id) &
              t.userId.equals(activeUserId) &
              t.deletedAt.isNull(),
        ))
        .getSingleOrNull();
  }

  /// Active external source IDs (e.g. `garmin:12345`) already imported.
  Future<Set<String>> importedExternalIds() async {
    final rows =
        await (db.selectOnly(db.matches)
              ..addColumns([db.matches.externalId])
              ..where(
                db.matches.userId.equals(activeUserId) &
                    db.matches.deletedAt.isNull() &
                    db.matches.externalId.isNotNull(),
              ))
            .get();
    return {for (final row in rows) ?row.read(db.matches.externalId)};
  }

  /// Persists a freshly processed import. Returns the new match id.
  Future<String> saveImportedMatch({
    required String userId,
    required String fileName,
    required Uint8List rawBytes,
    required DateTime playedAt,
    required List<TrackPoint> points,
    required Venue? venue,
    required MatchMetrics metrics,
    required SplitConfig splits,
    required MatchFormData form,
    String? externalId,
  }) => _mutate(() async {
    if (userId != 'local' && userId != activeUserId) {
      throw StateError('Akun aktif berubah.');
    }
    if (venue != null && venue.userId != activeUserId) {
      throw StateError('Venue tidak tersedia untuk akun aktif.');
    }
    final id = _uuid.v4();
    String? rawRel;
    try {
      rawRel = await store.saveRaw(id, fileName, rawBytes);
      await store.saveTrackCache(id, points);
      await db
          .into(db.matches)
          .insert(
            MatchesCompanion(
              id: Value(id),
              userId: Value(activeUserId),
              venueId: Value(venue?.id),
              attackDirection: Value(form.attackDirection.code),
              playedAt: Value(playedAt.toUtc()),
              title: Value(form.title),
              position: Value(form.position),
              scoreFor: Value(form.scoreFor),
              scoreAgainst: Value(form.scoreAgainst),
              goals: Value(form.goals),
              assists: Value(form.assists),
              rating: Value(form.rating),
              notes: Value(form.notes),
              durationSec: Value(metrics.activeDurationSec.round()),
              halfSplitJson: Value(jsonEncode(splits.toJson())),
              totalDistanceM: Value(metrics.totalDistanceM),
              topSpeedKmh: Value(metrics.topSpeedKmh),
              sprintCount: Value(metrics.sprintCount),
              avgHr: Value(metrics.avgHr?.round()),
              maxHr: Value(metrics.maxHr?.round()),
              workRateMpm: Value(metrics.workRateMpm),
              metricsJson: Value(
                jsonEncode({
                  ...metrics.toJson(),
                  if (form.scoreRecorded) 'scoreRecorded': true,
                }),
              ),
              rawFilePath: Value(rawRel),
              externalId: Value(externalId),
              syncStatus: const Value('pending_upload'),
              updatedAt: Value(DateTime.now().toUtc()),
              editTimestamp: Value(newEditTimestamp()),
            ),
          );
    } catch (_) {
      await store.deleteMatchFiles(id, rawRel);
      rethrow;
    }
    return id;
  });

  Future<void> updateMatchMetadata(String id, MatchFormData form) =>
      _mutate(() async {
        final existing = await matchById(id);
        if (existing == null) return;
        await (db.update(db.matches)..where(
              (t) =>
                  t.id.equals(id) &
                  t.userId.equals(activeUserId) &
                  t.deletedAt.isNull(),
            ))
            .write(
              MatchesCompanion(
                metricsJson: Value(
                  jsonEncode({
                    ..._metricsMap(existing.metricsJson),
                    'scoreRecorded': form.scoreRecorded,
                  }),
                ),
                title: Value(form.title),
                position: Value(form.position),
                scoreFor: Value(form.scoreFor),
                scoreAgainst: Value(form.scoreAgainst),
                goals: Value(form.goals),
                assists: Value(form.assists),
                rating: Value(form.rating),
                notes: Value(form.notes),
                attackDirection: Value(form.attackDirection.code),
                updatedAt: Value(DateTime.now().toUtc()),
                editTimestamp: Value(newEditTimestamp()),
                syncStatus: const Value('pending_upload'),
              ),
            );
      });

  /// Recomputes metrics + KDE with a new split / analytics config.
  Future<void> recomputeMatch(
    Match match,
    TrackCache cache,
    Venue? venue, {
    required SplitConfig splits,
    required AnalyticsConfig config,
  }) => _mutate(() async {
    if (match.userId != activeUserId ||
        (venue != null && venue.userId != activeUserId)) {
      throw StateError('Match atau venue tidak tersedia untuk akun aktif.');
    }
    var points = cache.points;
    if (venue != null) {
      final h = PitchCalibrator.homographyFor(
        VenueCorners.fromVenue(venue).corners,
      );
      if (h != null) points = PitchCalibrator.project(points, h);
    }
    final metrics = AnalyticsEngine.compute(points, splits, config: config);
    await store.saveTrackCache(match.id, points);
    await (db.update(db.matches)..where(
          (t) =>
              t.id.equals(match.id) &
              t.userId.equals(activeUserId) &
              t.deletedAt.isNull(),
        ))
        .write(
          MatchesCompanion(
            venueId: Value(venue?.id),
            halfSplitJson: Value(jsonEncode(splits.toJson())),
            totalDistanceM: Value(metrics.totalDistanceM),
            topSpeedKmh: Value(metrics.topSpeedKmh),
            sprintCount: Value(metrics.sprintCount),
            avgHr: Value(metrics.avgHr?.round()),
            maxHr: Value(metrics.maxHr?.round()),
            workRateMpm: Value(metrics.workRateMpm),
            durationSec: Value(metrics.activeDurationSec.round()),
            metricsJson: Value(
              jsonEncode({
                ...metrics.toJson(),
                if (match.hasScore) 'scoreRecorded': true,
              }),
            ),
            updatedAt: Value(DateTime.now().toUtc()),
            editTimestamp: Value(newEditTimestamp()),
            syncStatus: const Value('pending_upload'),
          ),
        );
  });

  Future<void> deleteMatch(String id) => _mutate(() async {
    final existing = await matchById(id);
    await (db.update(db.matches)..where(
          (t) =>
              t.id.equals(id) &
              t.userId.equals(activeUserId) &
              t.deletedAt.isNull(),
        ))
        .write(
          MatchesCompanion(
            deletedAt: Value(DateTime.now().toUtc()),
            syncStatus: const Value('pending_delete'),
            updatedAt: Value(DateTime.now().toUtc()),
            editTimestamp: Value(newEditTimestamp()),
          ),
        );
    if (existing != null) {
      await store.deleteMatchFiles(id, existing.rawFilePath);
    }
  });
}

/// Convenience: default split from FIT lap boundaries, else no-gap midpoint.
SplitConfig defaultSplitFor(double totalDurationSec, List<double> laps) {
  if (laps.isNotEmpty) {
    final first = laps.first;
    final second = laps.length > 1 ? laps[1] : first;
    return SplitConfig(
      firstHalfEndSec: first.clamp(0, totalDurationSec),
      secondHalfStartSec: second.clamp(first, totalDurationSec),
    );
  }
  return SplitConfig.noGap(totalDurationSec);
}

const AnalyticsConfig defaultAnalyticsConfig = AnalyticsConfig(
  sprintThresholdKmh: Defaults.defaultSprintThresholdKmh,
  maxHr: Defaults.defaultMaxHr,
);
