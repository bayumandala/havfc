import 'package:drift/drift.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../local/database.dart';
import '../repository.dart';
import 'supabase_service.dart';

class SyncReport {
  final int pushed;
  final int pulled;

  const SyncReport({required this.pushed, required this.pulled});
}

/// Offline-first sync queue (spec section 2 flow step 6).
/// Push pending local changes, then pull rows updated since last sync.
class SyncEngine {
  final HavfcRepository repo;
  final SupabaseService supabase;
  final SharedPreferences prefs;

  static const _lastSyncKey = 'last_sync_at';
  static const _bucket = 'fit-files';

  SyncEngine(this.repo, this.supabase, this.prefs);

  Future<SyncReport> sync() async {
    final userId = supabase.userId;
    final pendingVenues = await repo.db.select(repo.db.venues).get();
    await supabase.upsertRows(
      'venues',
      [for (final v in pendingVenues) _venueRow(v, userId)],
    );

    final pendingMatches = await (repo.db.select(repo.db.matches)
          ..where((t) =>
              t.syncStatus.equals('pending_upload') |
              t.syncStatus.equals('pending_delete')))
        .get();

    var pushed = 0;
    for (final m in pendingMatches) {
      await supabase.upsertRows('matches', [_matchRow(m, userId)]);
      if (m.syncStatus == 'pending_upload' && m.rawFilePath != null) {
        final bytes = await repo.store.loadRaw(m.rawFilePath!);
        if (bytes != null) {
          await supabase.uploadStorage(
              _bucket, _remoteFileName(userId, m.id, m.rawFilePath!), bytes);
        }
      }
      await (repo.db.update(repo.db.matches)..where((t) => t.id.equals(m.id)))
          .write(const MatchesCompanion(syncStatus: Value('synced')));
      pushed++;
    }

    final lastSync = DateTime.tryParse(prefs.getString(_lastSyncKey) ?? '');
    var pulled = 0;

    for (final row in await supabase.fetchSince('venues', lastSync)) {
      await _upsertLocalVenue(row);
      pulled++;
    }
    for (final row in await supabase.fetchSince('matches', lastSync)) {
      await _upsertLocalMatch(row);
      pulled++;
    }

    await prefs.setString(_lastSyncKey, DateTime.now().toUtc().toIso8601String());
    return SyncReport(pushed: pushed, pulled: pulled);
  }

  String _remoteFileName(String userId, String matchId, String localRelPath) {
    final name = localRelPath.replaceAll('\\', '/').split('/').last;
    return '$userId/matches/$matchId/$name';
  }

  Map<String, dynamic> _venueRow(Venue v, String userId) => {
        'id': v.id,
        'user_id': userId,
        'name': v.name,
        'format': v.format,
        'length_m': v.lengthM,
        'width_m': v.widthM,
        'corners_json': v.cornersJson,
        'center_lat': v.centerLat,
        'center_lon': v.centerLon,
        'updated_at': v.updatedAt.toUtc().toIso8601String(),
        'deleted_at': v.deletedAt?.toUtc().toIso8601String(),
      };

  Map<String, dynamic> _matchRow(Match m, String userId) => {
        'id': m.id,
        'user_id': userId,
        'venue_id': m.venueId,
        'attack_direction': m.attackDirection,
        'played_at': m.playedAt.toUtc().toIso8601String(),
        'title': m.title,
        'position': m.position,
        'score_for': m.scoreFor,
        'score_against': m.scoreAgainst,
        'goals': m.goals,
        'assists': m.assists,
        'rating': m.rating,
        'notes': m.notes,
        'duration_sec': m.durationSec,
        'half_split_json': m.halfSplitJson,
        'total_distance_m': m.totalDistanceM,
        'top_speed_kmh': m.topSpeedKmh,
        'sprint_count': m.sprintCount,
        'avg_hr': m.avgHr,
        'max_hr': m.maxHr,
        'work_rate_mpm': m.workRateMpm,
        'metrics_json': m.metricsJson,
        'raw_file_path': m.rawFilePath,
        'sync_status': 'synced',
        'updated_at': m.updatedAt.toUtc().toIso8601String(),
        'deleted_at': m.deletedAt?.toUtc().toIso8601String(),
      };

  DateTime? _dt(dynamic raw) =>
      raw == null ? null : DateTime.tryParse(raw.toString())?.toUtc();

  Future<void> _upsertLocalVenue(Map<String, dynamic> row) async {
    final updated = _dt(row['updated_at']);
    final existing = await (repo.db.select(repo.db.venues)
          ..where((t) => t.id.equals(row['id'] as String)))
        .getSingleOrNull();
    if (existing != null && updated != null && existing.updatedAt.isAfter(updated)) {
      return; // last write wins — local newer
    }
    await repo.db.into(repo.db.venues).insertOnConflictUpdate(VenuesCompanion(
          id: Value(row['id'] as String),
          userId: Value((row['user_id'] ?? 'local') as String),
          name: Value((row['name'] ?? '') as String),
          format: Value((row['format'] ?? '11v11') as String),
          lengthM: Value((row['length_m'] as num?)?.toDouble() ?? 105),
          widthM: Value((row['width_m'] as num?)?.toDouble() ?? 68),
          cornersJson: Value((row['corners_json'] ?? '[]') as String),
          centerLat: Value((row['center_lat'] as num?)?.toDouble() ?? 0),
          centerLon: Value((row['center_lon'] as num?)?.toDouble() ?? 0),
          updatedAt: Value(updated ?? DateTime.now().toUtc()),
          deletedAt: Value(_dt(row['deleted_at'])),
        ));
  }

  Future<void> _upsertLocalMatch(Map<String, dynamic> row) async {
    final updated = _dt(row['updated_at']);
    final exclusiveLocal = await (repo.db.select(repo.db.matches)
          ..where((t) => t.id.equals(row['id'] as String)))
        .getSingleOrNull();
    if (exclusiveLocal != null &&
        updated != null &&
        exclusiveLocal.updatedAt.isAfter(updated) &&
        exclusiveLocal.syncStatus != 'synced') {
      return;
    }
    final id = row['id'] as String;
    final rawFilePath = row['raw_file_path'] as String?;
    if (rawFilePath != null && await repo.store.loadRaw(rawFilePath) == null) {
      final downloaded = await supabase.downloadStorage(
          _bucket, _remoteFileName(supabase.userId, id, rawFilePath));
      if (downloaded != null) {
        await repo.store.writeRawAt(rawFilePath, downloaded);
      }
    }
    await repo.db.into(repo.db.matches).insertOnConflictUpdate(MatchesCompanion(
          id: Value(id),
          userId: Value((row['user_id'] ?? 'local') as String),
          venueId: Value(row['venue_id'] as String?),
          attackDirection: Value((row['attack_direction'] ?? 'right') as String),
          playedAt: Value(_dt(row['played_at']) ?? DateTime.now().toUtc()),
          title: Value((row['title'] ?? 'Match') as String),
          position: Value((row['position'] ?? '') as String),
          scoreFor: Value((row['score_for'] as num?)?.toInt() ?? 0),
          scoreAgainst: Value((row['score_against'] as num?)?.toInt() ?? 0),
          goals: Value((row['goals'] as num?)?.toInt() ?? 0),
          assists: Value((row['assists'] as num?)?.toInt() ?? 0),
          rating: Value((row['rating'] as num?)?.toDouble()),
          notes: Value((row['notes'] ?? '') as String),
          durationSec: Value((row['duration_sec'] as num?)?.toInt() ?? 0),
          halfSplitJson: Value(row['half_split_json'] as String?),
          totalDistanceM: Value((row['total_distance_m'] as num?)?.toDouble() ?? 0),
          topSpeedKmh: Value((row['top_speed_kmh'] as num?)?.toDouble() ?? 0),
          sprintCount: Value((row['sprint_count'] as num?)?.toInt() ?? 0),
          avgHr: Value((row['avg_hr'] as num?)?.toInt()),
          maxHr: Value((row['max_hr'] as num?)?.toInt()),
          workRateMpm: Value((row['work_rate_mpm'] as num?)?.toDouble() ?? 0),
          metricsJson: Value((row['metrics_json'] ?? '{}') as String),
          rawFilePath: Value(rawFilePath),
          syncStatus: const Value('synced'),
          updatedAt: Value(updated ?? DateTime.now().toUtc()),
          deletedAt: Value(_dt(row['deleted_at'])),
        ));
  }
}
