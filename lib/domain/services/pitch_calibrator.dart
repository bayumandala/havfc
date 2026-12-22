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

  factory VenueCorners.fromVenue(Venue venue) =>
      VenueCorners.parse(venue.cornersJson);

  /// Returns empty corners for malformed stored JSON.
  factory VenueCorners.parse(String json) {
    final Object? raw;
    try {
      raw = jsonDecode(json);
    } on FormatException {
      return const VenueCorners([]);
    }
    if (raw is! List || raw.length != 4) {
      return const VenueCorners([]);
    }
    final corners = <List<double>>[];
    for (final point in raw) {
      if (point is! List || point.length != 2) return const VenueCorners([]);
      final lat = point[0];
      final lon = point[1];
      if (lat is! num || lon is! num) return const VenueCorners([]);
      corners.add([lat.toDouble(), lon.toDouble()]);
    }
    if (!corners.every(_isGeographicCorner)) return const VenueCorners([]);
    return VenueCorners(corners);
  }

  String toJson() => jsonEncode(corners);

  Homography? get homography => PitchCalibrator.homographyFor(corners);

  /// Legacy callers use zero dimensions when calibration is unavailable.
  ({double lengthM, double widthM}) get dimensionsM =>
      _validatedDimensionsM ?? (lengthM: 0, widthM: 0);

  ({double lengthM, double widthM})? get _validatedDimensionsM {
    if (homography == null) return null;
    double edge(int a, int b) =>
        haversineM(corners[a][0], corners[a][1], corners[b][0], corners[b][1]);
    final lengthM = (edge(0, 1) + edge(3, 2)) / 2;
    final widthM = (edge(0, 3) + edge(1, 2)) / 2;
    if (!lengthM.isFinite || !widthM.isFinite || lengthM <= 0 || widthM <= 0) {
      return null;
    }
    return (lengthM: lengthM, widthM: widthM);
  }
}

bool _isGeographicCorner(List<double> point) =>
    point.length == 2 &&
    point[0].isFinite &&
    point[0].abs() <= 90 &&
    point[1].isFinite &&
    point[1].abs() <= 180;

class PitchCalibrator {
  /// Field dimensions from a valid calibration, or null when unavailable.
  static ({double lengthM, double widthM})? dimensionsForVenue(Venue? venue) =>
      venue == null
      ? null
      : VenueCorners.fromVenue(venue)._validatedDimensionsM;

  /// Maps geographic coordinates (lon, lat) of 4 corners to unit square:
  /// TL (0,0), TR (1,0), BR (1,1), BL (0,1).
  static Homography? homographyFor(List<List<double>> corners) {
    if (corners.length != 4 || !corners.every(_isGeographicCorner)) return null;
    if (!_hasConsistentTurns(corners)) return null;

    final src = [
      for (final c in corners) [c[1], c[0]], // x=lon, y=lat
    ];
    const dst = [
      [0.0, 0.0],
      [1.0, 0.0],
      [1.0, 1.0],
      [0.0, 1.0],
    ];
    final projection = Homography.fromCorrespondences(src, dst);
    if (projection == null || !projection.m.every((value) => value.isFinite)) {
      return null;
    }
    return projection;
  }

  /// A pitch must be a convex quadrilateral without repeated or collinear corners.
  static bool _hasConsistentTurns(List<List<double>> corners) {
    double? firstTurn;
    for (var i = 0; i < 4; i++) {
      final a = corners[i];
      final b = corners[(i + 1) % 4];
      final c = corners[(i + 2) % 4];
      final turn =
          (b[0] - a[0]) * (c[1] - b[1]) - (b[1] - a[1]) * (c[0] - b[0]);
      if (turn == 0 || (firstTurn != null && firstTurn.sign != turn.sign)) {
        return false;
      }
      firstTurn ??= turn;
    }
    return true;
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
