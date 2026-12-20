import 'dart:convert';

import '../../core/constants/defaults.dart';
import '../../core/utils/geo.dart';
import '../../core/utils/homography.dart';
import '../../data/local/database.dart';
import '../models/track_point.dart';

/// 4 GPS corners in order TL, TR, BR, BL. Each corner is [lat, lon].
class VenueCorners {
  final List<List<double>> corners;

  const VenueCorners(this.corners);

  factory VenueCorners.fromVenue(Venue v) {
    final raw = jsonDecode(v.cornersJson) as List;
    return VenueCorners([
      for (final c in raw) [(c as List)[0].toDouble(), c[1].toDouble()],
    ]);
  }

  factory VenueCorners.parse(String json) {
    final raw = jsonDecode(json) as List;
    return VenueCorners([
      for (final c in raw) [(c as List)[0].toDouble(), c[1].toDouble()],
    ]);
  }

  String toJson() => jsonEncode(corners);

  /// Approximate field dimensions from the four surveyed edges.
  ({double lengthM, double widthM}) get dimensionsM {
    if (corners.length != 4) return (lengthM: 0, widthM: 0);
    double edge(int a, int b) =>
        haversineM(corners[a][0], corners[a][1], corners[b][0], corners[b][1]);
    return (
      lengthM: (edge(0, 1) + edge(3, 2)) / 2,
      widthM: (edge(0, 3) + edge(1, 2)) / 2,
    );
  }
}

class PitchCalibrator {
  /// Maps geographic coordinates (lon, lat) of 4 corners to unit square:
  /// TL (0,0), TR (1,0), BR (1,1), BL (0,1).
  static Homography? homographyFor(List<List<double>> corners) {
    if (corners.length != 4) return null;
    final src = [
      for (final c in corners) [c[1], c[0]], // x=lon, y=lat
    ];
    const dst = [
      [0.0, 0.0],
      [1.0, 0.0],
      [1.0, 1.0],
      [0.0, 1.0],
    ];
    return Homography.fromCorrespondences(src, dst);
  }

  static List<TrackPoint> project(List<TrackPoint> points, Homography h) {
    return [
      for (final p in points)
        () {
          final uv = h.apply(p.lon, p.lat);
          if (uv == null) return p;
          return p.withPitch(uv[0].clamp(0.0, 1.0), uv[1].clamp(0.0, 1.0));
        }(),
    ];
  }

  /// Nearest venue whose center is within [radiusM] of the point.
  static Venue? detectVenue(
    List<Venue> venues,
    double lat,
    double lon, {
    double radiusM = Defaults.autoVenueRadiusM,
  }) {
    Venue? best;
    var bestDist = double.infinity;
    for (final v in venues) {
      if (v.deletedAt != null) continue;
      final d = haversineM(lat, lon, v.centerLat, v.centerLon);
      if (d < radiusM && d < bestDist) {
        best = v;
        bestDist = d;
      }
    }
    return best;
  }

  static ({double lat, double lon}) centroid(List<RawSample> samples) {
    var lat = 0.0, lon = 0.0;
    for (final s in samples) {
      lat += s.lat;
      lon += s.lon;
    }
    final n = samples.length;
    return n == 0 ? (lat: 0.0, lon: 0.0) : (lat: lat / n, lon: lon / n);
  }
}
