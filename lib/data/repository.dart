import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../core/constants/defaults.dart';
import '../domain/models/match_metrics.dart';
import '../domain/models/attack_direction.dart';
import '../domain/models/track_point.dart';
import '../domain/services/analytics_engine.dart';
import '../domain/services/pitch_calibrator.dart';
import 'local/database.dart';
import 'local/match_store.dart';

const _uuid = Uuid();

class MatchFormData {
  final String title;
  final String position;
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

  HavfcRepository(this.db, this.store);

  // ---------- Venues ----------

  Stream<List<Venue>> watchVenues() {
    return (db.select(db.venues)
          ..where((t) => t.deletedAt.isNull())
          ..orderBy([(t) => OrderingTerm.desc(t.updatedAt)]))
        .watch();
  }

  Future<List<Venue>> allVenues() {
    return (db.select(db.venues)..where((t) => t.deletedAt.isNull())).get();
  }

  Future<String> saveVenue({
    String? id,
    required String name,
    required String format,
    required double lengthM,
    required double widthM,
    required VenueCorners corners,
    String userId = 'local',
  }) async {
    final venueId = id ?? _uuid.v4();
    var lat = 0.0, lon = 0.0;
    for (final c in corners.corners) {
      lat += c[0];
      lon += c[1];
    }
    final n = corners.corners.isEmpty ? 1 : corners.corners.length;
    await db.into(db.venues).insertOnConflictUpdate(VenuesCompanion(
          id: Value(venueId),
          userId: Value(userId),
          name: Value(name),
          format: Value(format),
          lengthM: Value(lengthM),
          widthM: Value(widthM),
          cornersJson: Value(corners.toJson()),
          centerLat: Value(lat / n),
          centerLon: Value(lon / n),
          updatedAt: Value(DateTime.now().toUtc()),
          deletedAt: const Value(null),
        ));
    return venueId;
  }

  Future<void> deleteVenue(String id) async {
    await (db.update(db.venues)..where((t) => t.id.equals(id))).write(
      VenuesCompanion(
        deletedAt: Value(DateTime.now().toUtc()),
        updatedAt: Value(DateTime.now().toUtc()),
      ),
    );
  }

  // ---------- Matches ----------

  Stream<List<Match>> watchMatches() {
    return (db.select(db.matches)
          ..where((t) => t.deletedAt.isNull())
          ..orderBy([(t) => OrderingTerm.desc(t.playedAt)]))
        .watch();
  }

  Future<List<Match>> allMatches() {
    return (db.select(db.matches)..where((t) => t.deletedAt.isNull())).get();
  }

  Future<Match?> matchById(String id) {
    return (db.select(db.matches)..where((t) => t.id.equals(id)))
        .getSingleOrNull();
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
  }) async {
    final id = _uuid.v4();
    final rawRel = await store.saveRaw(id, fileName, rawBytes);
    await store.saveTrackCache(id, points);
    await db.into(db.matches).insert(MatchesCompanion(
          id: Value(id),
          userId: Value(userId),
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
          metricsJson: Value(jsonEncode(metrics.toJson())),
          rawFilePath: Value(rawRel),
          syncStatus: const Value('pending_upload'),
          updatedAt: Value(DateTime.now().toUtc()),
        ));
    return id;
  }

  Future<void> updateMatchMetadata(String id, MatchFormData form) async {
    await (db.update(db.matches)..where((t) => t.id.equals(id))).write(
      MatchesCompanion(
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
        syncStatus: const Value('pending_upload'),
      ),
    );
  }

  /// Recomputes metrics + KDE with a new split / analytics config.
  Future<void> recomputeMatch(
    Match match,
    TrackCache cache,
    Venue? venue, {
    required SplitConfig splits,
    required AnalyticsConfig config,
  }) async {
    var points = cache.points;
    if (venue != null) {
      final h = PitchCalibrator.homographyFor(VenueCorners.fromVenue(venue).corners);
      if (h != null) points = PitchCalibrator.project(points, h);
    }
    final metrics = AnalyticsEngine.compute(points, splits, config: config);
    await store.saveTrackCache(match.id, points);
    await (db.update(db.matches)..where((t) => t.id.equals(match.id))).write(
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
        metricsJson: Value(jsonEncode(metrics.toJson())),
        updatedAt: Value(DateTime.now().toUtc()),
        syncStatus: const Value('pending_upload'),
      ),
    );
  }

  Future<void> deleteMatch(String id) async {
    await (db.update(db.matches)..where((t) => t.id.equals(id))).write(
      MatchesCompanion(
        deletedAt: Value(DateTime.now().toUtc()),
        syncStatus: const Value('pending_delete'),
        updatedAt: Value(DateTime.now().toUtc()),
      ),
    );
  }

  /// Assigns (or clears) a venue on an existing match and re-projects.
  Future<void> assignVenue(Match match, Venue? venue, MatchMetrics metrics) async {
    await (db.update(db.matches)..where((t) => t.id.equals(match.id))).write(
      MatchesCompanion(
        venueId: Value(venue?.id),
        metricsJson: Value(jsonEncode(metrics.toJson())),
        updatedAt: Value(DateTime.now().toUtc()),
        syncStatus: const Value('pending_upload'),
      ),
    );
  }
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
