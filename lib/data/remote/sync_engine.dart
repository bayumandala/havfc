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

class SyncEngine {
  final HavfcRepository repo;
  final SupabaseService supabase;
  final SharedPreferences prefs;

  static const _bucket = 'fit-files';

  SyncEngine(this.repo, this.supabase, this.prefs);

  static String cursorKey(String userId, String table) =>
      'last_sync_at:$userId:$table';

  Future<SyncReport> sync() async {
    final userId = repo.activeUserId;
    if (supabase.currentUser?.id != userId) {
      throw StateError('Sesi Google diperlukan untuk sinkronisasi.');
    }
    var pushed = 0;
    var pulled = 0;
    final db = repo.db;

    final profiles =
        await (db.select(db.userProfiles)..where(
              (t) =>
                  t.userId.equals(userId) &
                  t.syncStatus.equals('pending_upload'),
            ))
            .get();
    for (final profile in profiles) {
      pushed += await _push(
        'profiles',
        'user_id',
        {
          'user_id': userId,
          'email': profile.email,
          'display_name': profile.displayName,
          'avatar_url': profile.avatarUrl,
          'modified_at':
              profile.editTimestamp ??
              profile.updatedAt.toUtc().toIso8601String(),
        },
        () async =>
            profile ==
            await (db.select(
              db.userProfiles,
            )..where((t) => t.userId.equals(userId))).getSingleOrNull(),
      );
    }

    final venues =
        await (db.select(db.venues)..where(
              (t) =>
                  t.userId.equals(userId) &
                  (t.syncStatus.isNull() | t.syncStatus.equals('synced').not()),
            ))
            .get();
    for (final venue in venues) {
      pushed += await _push(
        'venues',
        'id',
        _venueRow(venue, userId),
        () async =>
            venue ==
            await (db.select(
              db.venues,
            )..where((t) => t.id.equals(venue.id))).getSingleOrNull(),
      );
    }

    final matches =
        await (db.select(db.matches)..where(
              (t) =>
                  t.userId.equals(userId) & t.syncStatus.equals('synced').not(),
            ))
            .get();
    for (final match in matches) {
      final row = _matchRow(match, userId);
      final path = match.rawFilePath;
      if (path != null && match.deletedAt == null) {
        final object = matchStoragePath(userId, match.id, path);
        final remote = await supabase.fetchRow('matches', 'id', match.id);
        final existingPath = remote?['raw_file_path'] as String?;
        row['raw_file_path'] = existingPath;
        if (existingPath != object) {
          final gzip = await repo.exclusive(() => repo.store.loadGzip(path));
          if (gzip != null) {
            _checkAccount(userId);
            await supabase.uploadStorage(_bucket, object, gzip);
            row['raw_file_path'] = object;
          } else if (existingPath == null) {
            throw StateError('File raw match tidak tersedia.');
          }
        }
      } else {
        row['raw_file_path'] = null;
      }
      pushed += await _push(
        'matches',
        'id',
        row,
        () async =>
            match ==
            await (db.select(
              db.matches,
            )..where((t) => t.id.equals(match.id))).getSingleOrNull(),
      );
    }

    for (final table in ['profiles', 'venues', 'matches']) {
      final key = cursorKey(userId, table);
      final since = DateTime.tryParse(prefs.getString(key) ?? '');
      var latest = since;
      await for (final row in supabase.fetchSince(
        table,
        table == 'profiles' ? 'user_id' : 'id',
        userId,
        since,
      )) {
        final changed = await repo.exclusive(() async {
          _checkAccount(userId);
          return _apply(table, row);
        });
        if (changed) pulled++;
        final timestamp = DateTime.parse(row['updated_at'] as String);
        if (latest == null || timestamp.isAfter(latest)) latest = timestamp;
      }
      _checkAccount(userId);
      if (latest != null && latest != since) {
        await prefs.setString(key, latest.toUtc().toIso8601String());
      }
    }
    return SyncReport(pushed: pushed, pulled: pulled);
  }

  void _checkAccount(String userId) {
    if (repo.activeUserId != userId || supabase.currentUser?.id != userId) {
      throw StateError('Akun aktif berubah saat sinkronisasi.');
    }
  }

  Future<int> _push(
    String table,
    String key,
    Map<String, dynamic> row,
    Future<bool> Function() stillCurrent,
  ) async {
    final userId = row['user_id'] as String;
    _checkAccount(userId);
    final authoritative =
        await supabase.upsertRow(table, row) ??
        await supabase.fetchRow(table, key, row[key] as String);
    if (authoritative == null) throw StateError('Baris cloud tidak tersedia.');
    await repo.exclusive(() async {
      _checkAccount(userId);
      if (await stillCurrent()) await _apply(table, authoritative, force: true);
    });
    return 1;
  }

  Future<bool> _apply(
    String table,
    Map<String, dynamic> row, {
    bool force = false,
  }) => switch (table) {
    'profiles' => _upsertLocalProfile(row, force),
    'venues' => _upsertLocalVenue(row, force),
    'matches' => _upsertLocalMatch(row, force),
    _ => throw ArgumentError.value(table),
  };

  Future<bool> _upsertLocalProfile(Map<String, dynamic> row, bool force) async {
    final db = repo.db;
    final id = row['user_id'] as String;
    final changedAt = DateTime.parse(row['modified_at'] as String);
    final existing = await (db.select(
      db.userProfiles,
    )..where((t) => t.userId.equals(id))).getSingleOrNull();
    if (!force &&
        existing != null &&
        (existing.syncStatus != 'synced' ||
            !changedAt.isAfter(
              _dt(existing.editTimestamp) ?? existing.updatedAt,
            ))) {
      return false;
    }
    await db
        .into(db.userProfiles)
        .insertOnConflictUpdate(
          UserProfilesCompanion(
            userId: Value(id),
            email: Value(row['email'] as String?),
            displayName: Value(row['display_name'] as String?),
            avatarUrl: Value(row['avatar_url'] as String?),
            syncStatus: const Value('synced'),
            updatedAt: Value(changedAt),
            editTimestamp: Value(changedAt.toUtc().toIso8601String()),
          ),
        );
    return true;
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
    'modified_at': v.editTimestamp ?? v.updatedAt.toUtc().toIso8601String(),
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
    'external_id': m.externalId,
    'sync_status': 'synced',
    'modified_at': m.editTimestamp ?? m.updatedAt.toUtc().toIso8601String(),
    'deleted_at': m.deletedAt?.toUtc().toIso8601String(),
  };

  DateTime? _dt(dynamic raw) =>
      raw == null ? null : DateTime.tryParse(raw.toString())?.toUtc();

  Future<bool> _upsertLocalVenue(Map<String, dynamic> row, bool force) async {
    final updated = DateTime.parse(row['modified_at'] as String);
    final existing = await (repo.db.select(
      repo.db.venues,
    )..where((t) => t.id.equals(row['id'] as String))).getSingleOrNull();
    if (existing != null &&
        (existing.userId != row['user_id'] ||
            (!force &&
                (existing.syncStatus != 'synced' ||
                    !updated.isAfter(
                      _dt(existing.editTimestamp) ?? existing.updatedAt,
                    ))))) {
      return false;
    }
    await repo.db
        .into(repo.db.venues)
        .insertOnConflictUpdate(
          VenuesCompanion(
            id: Value(row['id'] as String),
            userId: Value((row['user_id'] ?? 'local') as String),
            name: Value((row['name'] ?? '') as String),
            format: Value((row['format'] ?? '11v11') as String),
            lengthM: Value((row['length_m'] as num?)?.toDouble() ?? 105),
            widthM: Value((row['width_m'] as num?)?.toDouble() ?? 68),
            cornersJson: Value((row['corners_json'] ?? '[]') as String),
            centerLat: Value((row['center_lat'] as num?)?.toDouble() ?? 0),
            centerLon: Value((row['center_lon'] as num?)?.toDouble() ?? 0),
            updatedAt: Value(updated),
            editTimestamp: Value(updated.toUtc().toIso8601String()),
            deletedAt: Value(_dt(row['deleted_at'])),
            syncStatus: const Value('synced'),
          ),
        );
    return true;
  }

  Future<bool> _upsertLocalMatch(Map<String, dynamic> row, bool force) async {
    final updated = DateTime.parse(row['modified_at'] as String);
    final id = row['id'] as String;
    final existing = await (repo.db.select(
      repo.db.matches,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    if (existing != null &&
        (existing.userId != row['user_id'] ||
            (!force &&
                (existing.syncStatus != 'synced' ||
                    !updated.isAfter(
                      _dt(existing.editTimestamp) ?? existing.updatedAt,
                    ))))) {
      return false;
    }
    final cloudPath = row['raw_file_path'] as String?;
    final ext = cloudPath?.toLowerCase().endsWith('.gpx.gz') == true
        ? 'gpx'
        : 'fit';
    final rawFilePath = cloudPath == null ? null : 'fit/$id.$ext.gz';
    if (existing != null &&
        (existing.venueId != row['venue_id'] ||
            existing.rawFilePath?.replaceAll(r'\', '/') != rawFilePath ||
            row['deleted_at'] != null)) {
      final oldPath = existing.rawFilePath;
      final invalidateRaw = oldPath?.replaceAll(r'\', '/') != rawFilePath;
      await repo.store.deleteMatchFiles(id, invalidateRaw ? oldPath : null);
    }
    await repo.db
        .into(repo.db.matches)
        .insertOnConflictUpdate(
          MatchesCompanion(
            id: Value(id),
            userId: Value((row['user_id'] ?? 'local') as String),
            venueId: Value(row['venue_id'] as String?),
            attackDirection: Value(
              (row['attack_direction'] ?? 'right') as String,
            ),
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
            totalDistanceM: Value(
              (row['total_distance_m'] as num?)?.toDouble() ?? 0,
            ),
            topSpeedKmh: Value((row['top_speed_kmh'] as num?)?.toDouble() ?? 0),
            sprintCount: Value((row['sprint_count'] as num?)?.toInt() ?? 0),
            avgHr: Value((row['avg_hr'] as num?)?.toInt()),
            maxHr: Value((row['max_hr'] as num?)?.toInt()),
            workRateMpm: Value((row['work_rate_mpm'] as num?)?.toDouble() ?? 0),
            metricsJson: Value((row['metrics_json'] ?? '{}') as String),
            rawFilePath: Value(rawFilePath),
            externalId: row.containsKey('external_id')
                ? Value(row['external_id'] as String?)
                : existing != null
                ? Value(existing.externalId)
                : const Value.absent(),
            syncStatus: const Value('synced'),
            updatedAt: Value(updated),
            editTimestamp: Value(updated.toUtc().toIso8601String()),
            deletedAt: Value(_dt(row['deleted_at'])),
          ),
        );
    return true;
  }
}
