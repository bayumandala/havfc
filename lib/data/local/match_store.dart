import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../domain/models/track_point.dart';
import '../../core/constants/defaults.dart';
import '../../core/utils/kde.dart';

class TrackCache {
  final List<TrackPoint> points;
  final List<double> kde;
  final int kdeCols;
  final int kdeRows;

  const TrackCache({
    required this.points,
    required this.kde,
    required this.kdeCols,
    required this.kdeRows,
  });
}

/// Stores raw activity files (gzipped) and parsed track caches on disk.
class MatchStore {
  final Directory root;
  Future<TrackCache?> Function(String)? trackCacheLoader;

  MatchStore(this.root);

  static Future<MatchStore> open() async {
    final base = await getApplicationSupportDirectory();
    final dir = Directory(p.join(base.path, 'havfc'));
    await dir.create(recursive: true);
    return MatchStore(dir);
  }

  Future<void> _writeAtomic(File target, List<int> bytes) async {
    await target.parent.create(recursive: true);
    final tmp = File('${target.path}.tmp');
    try {
      await tmp.writeAsBytes(bytes, flush: true);
      await tmp.rename(target.path);
    } catch (_) {
      if (await tmp.exists()) await tmp.delete();
      rethrow;
    }
  }

  Future<String> saveRaw(
    String matchId,
    String fileName,
    Uint8List bytes,
  ) async {
    final ext = fileName.toLowerCase().endsWith('.gpx') ? 'gpx' : 'fit';
    final rel = p.join('fit', '$matchId.$ext.gz');
    final gz = GZipEncoder().encode(bytes);
    await _writeAtomic(File(p.join(root.path, rel)), gz);
    return rel;
  }

  /// Writes raw bytes (gzipped on disk) at an existing relative path.
  Future<void> writeRawAt(String relPath, Uint8List bytes) async {
    final gz = GZipEncoder().encode(bytes);
    await _writeAtomic(File(p.join(root.path, relPath)), gz);
  }

  Future<Uint8List?> loadRaw(String relPath) async {
    final f = File(p.join(root.path, relPath));
    if (!await f.exists()) return null;
    final gz = await f.readAsBytes();
    return Uint8List.fromList(GZipDecoder().decodeBytes(gz));
  }

  Future<Uint8List?> loadGzip(String relPath) async {
    final file = File(p.join(root.path, relPath));
    return await file.exists() ? file.readAsBytes() : null;
  }

  Future<Uint8List> writeGzipAt(String relPath, Uint8List gzip) async {
    // Historical cloud objects carried plain bytes under a .gz filename.
    if (gzip.length < 2 || gzip[0] != 0x1f || gzip[1] != 0x8b) {
      await writeRawAt(relPath, gzip);
      return gzip;
    }
    final bytes = Uint8List.fromList(GZipDecoder().decodeBytes(gzip));
    await _writeAtomic(File(p.join(root.path, relPath)), gzip);
    return bytes;
  }

  Future<TrackCache> saveTrackCache(
    String matchId,
    List<TrackPoint> points, {
    double sigmaCells = Defaults.kdeSigmaCells,
  }) async {
    final dir = Directory(p.join(root.path, 'tracks'));
    final normalized = [
      for (final pt in points)
        if (pt.x != null && pt.y != null) [pt.x!, pt.y!],
    ];
    final grid = kdeGrid(
      normalized,
      Defaults.kdeGridCols,
      Defaults.kdeGridRows,
      sigmaCells: sigmaCells,
    );
    final payload = jsonEncode({
      'points': [for (final pt in points) pt.toJson()],
      'kde': grid,
      'kdeCols': Defaults.kdeGridCols,
      'kdeRows': Defaults.kdeGridRows,
    });
    final gz = GZipEncoder().encode(utf8.encode(payload));
    await _writeAtomic(File(p.join(dir.path, '$matchId.json.gz')), gz);
    return TrackCache(
      points: points,
      kde: grid,
      kdeCols: Defaults.kdeGridCols,
      kdeRows: Defaults.kdeGridRows,
    );
  }

  Future<TrackCache?> loadTrackCache(String matchId) =>
      trackCacheLoader?.call(matchId) ?? readTrackCache(matchId);

  Future<TrackCache?> readTrackCache(String matchId) async {
    final f = File(p.join(root.path, 'tracks', '$matchId.json.gz'));
    if (!await f.exists()) return null;
    try {
      final gz = await f.readAsBytes();
      final json = jsonDecode(
        utf8.decode(GZipDecoder().decodeBytes(gz)),
      ) as Map<String, dynamic>;
      return TrackCache(
        points: [
          for (final pt in json['points'] as List)
            TrackPoint.fromJson(pt as Map<String, dynamic>),
        ],
        kde: [for (final v in json['kde'] as List) (v as num).toDouble()],
        kdeCols: (json['kdeCols'] as num).toInt(),
        kdeRows: (json['kdeRows'] as num).toInt(),
      );
    } on FormatException {
      await f.delete();
      return null;
    } on TypeError {
      await f.delete();
      return null;
    }
  }

  Future<void> clearAccountFiles() async {
    for (final name in ['fit', 'tracks']) {
      final directory = Directory(p.join(root.path, name));
      if (await directory.exists()) await directory.delete(recursive: true);
    }
  }

  Future<void> deleteMatchFiles(String matchId, String? rawRelPath) async {
    final track = File(p.join(root.path, 'tracks', '$matchId.json.gz'));
    if (await track.exists()) await track.delete();
    if (rawRelPath != null) {
      final raw = File(p.join(root.path, rawRelPath));
      if (await raw.exists()) await raw.delete();
    }
  }
}
