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

  MatchStore(this.root);

  static Future<MatchStore> open() async {
    final base = await getApplicationSupportDirectory();
    final dir = Directory(p.join(base.path, 'havfc'));
    await dir.create(recursive: true);
    return MatchStore(dir);
  }

  Future<String> saveRaw(String matchId, String fileName, Uint8List bytes) async {
    final dir = Directory(p.join(root.path, 'fit'));
    await dir.create(recursive: true);
    final ext = fileName.toLowerCase().endsWith('.gpx') ? 'gpx' : 'fit';
    final rel = p.join('fit', '$matchId.$ext.gz');
    final gz = GZipEncoder().encode(bytes);
    await File(p.join(root.path, rel)).writeAsBytes(gz);
    return rel;
  }

  /// Writes raw bytes (gzipped on disk) at an existing relative path.
  Future<void> writeRawAt(String relPath, Uint8List bytes) async {
    final gz = GZipEncoder().encode(bytes);
    final f = File(p.join(root.path, relPath));
    await f.parent.create(recursive: true);
    await f.writeAsBytes(gz);
  }

  Future<Uint8List?> loadRaw(String relPath) async {
    final f = File(p.join(root.path, relPath));
    if (!await f.exists()) return null;
    final gz = await f.readAsBytes();
    return Uint8List.fromList(GZipDecoder().decodeBytes(gz));
  }

  Future<void> saveTrackCache(
    String matchId,
    List<TrackPoint> points, {
    double sigmaCells = Defaults.kdeSigmaCells,
  }) async {
    final dir = Directory(p.join(root.path, 'tracks'));
    await dir.create(recursive: true);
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
    await File(p.join(dir.path, '$matchId.json.gz')).writeAsBytes(gz);
  }

  Future<TrackCache?> loadTrackCache(String matchId) async {
    final f = File(p.join(root.path, 'tracks', '$matchId.json.gz'));
    if (!await f.exists()) return null;
    final gz = await f.readAsBytes();
    final json = jsonDecode(utf8.decode(GZipDecoder().decodeBytes(gz)))
        as Map<String, dynamic>;
    return TrackCache(
      points: [
        for (final pt in json['points'] as List)
          TrackPoint.fromJson(pt as Map<String, dynamic>),
      ],
      kde: [for (final v in json['kde'] as List) (v as num).toDouble()],
      kdeCols: (json['kdeCols'] as num).toInt(),
      kdeRows: (json['kdeRows'] as num).toInt(),
    );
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
