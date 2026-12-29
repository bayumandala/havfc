import '../../core/constants/defaults.dart';
import '../../core/utils/homography.dart';
import '../../core/utils/kde.dart';
import 'track_interpolation.dart';
import '../models/match_metrics.dart';

enum PitchLocation { inside, outside, unavailable }

class PitchDisplayPoint {
  final DisplayTrackPoint point;
  final PitchLocation location;
  final double? x;
  final double? y;

  const PitchDisplayPoint._(this.point, this.location, this.x, this.y);

  bool get isEstimated => point.isEstimated;
}

class PitchDisplayData {
  final List<PitchDisplayPoint> points;
  final List<PitchDisplayPoint> insidePoints;
  final List<double> kde;

  int get kdeCols => Defaults.kdeGridCols;
  int get kdeRows => Defaults.kdeGridRows;

  PitchDisplayData._(this.points, this.insidePoints, this.kde);
}

/// Projects positions for the pitch display while preserving source telemetry.
PitchDisplayData buildPitchDisplay(
  List<DisplayTrackPoint> points,
  Homography projection,
) {
  final classified = [
    for (final point in points) _projectPoint(point, projection),
  ];
  return _fromPoints(classified);
}

enum PitchPeriod { all, first, second }

extension PitchAnalysis on PitchDisplayData {
  PitchDisplayData during(SplitConfig split, PitchPeriod period) {
    return _fromPoints(
      points.where((p) {
        final first = p.point.t <= split.firstHalfEndSec;
        final second = p.point.t >= split.secondHalfStartSec && !first;
        return switch (period) {
          PitchPeriod.all => first || second,
          PitchPeriod.first => first,
          PitchPeriod.second => second,
        };
      }).toList(),
    );
  }

  // Cap gaps so an interruption in GPS reception never dominates a zone.
  Map<String, double> distribution(SplitConfig split, bool startsRight) {
    final seconds = List<double>.filled(6, 0);
    double total = 0;
    for (var i = 0; i + 1 < points.length; i++) {
      final p = points[i];
      if (p.location != PitchLocation.inside ||
          p.isEstimated ||
          points[i + 1].isEstimated) {
        continue;
      }
      final t = p.point.t;
      final end = points[i + 1].point.t;
      final dt = end - t;
      if (dt <= 0 ||
          dt > 5 ||
          (t < split.secondHalfStartSec && end > split.firstHalfEndSec)) {
        continue;
      }
      final right = startsRight != (t >= split.secondHalfStartSec);
      final x = right ? p.x! : 1 - p.x!;
      final y = right ? p.y! : 1 - p.y!;
      seconds[(x * 3).floor().clamp(0, 2).toInt()] += dt;
      seconds[3 + (y * 3).floor().clamp(0, 2).toInt()] += dt;
      total += dt;
    }
    if (total == 0) return {};
    const labels = [
      'Bertahan',
      'Tengah',
      'Menyerang',
      'Kiri',
      'Poros',
      'Kanan',
    ];
    return {
      for (var i = 0; i < labels.length; i++) labels[i]: seconds[i] / total,
    };
  }
}

PitchDisplayData _fromPoints(List<PitchDisplayPoint> classified) {
  final inside = [
    for (final point in classified)
      if (point.location == PitchLocation.inside) point,
  ];
  final grid = kdeGrid(
    [
      for (final point in inside)
        if (!point.isEstimated) [point.x!, point.y!],
    ],
    Defaults.kdeGridCols,
    Defaults.kdeGridRows,
    sigmaCells: Defaults.kdeSigmaCells,
  );
  return PitchDisplayData._(
    List.unmodifiable(classified),
    List.unmodifiable(inside),
    List.unmodifiable(grid),
  );
}

PitchDisplayPoint _projectPoint(
  DisplayTrackPoint point,
  Homography projection,
) {
  final uv = projection.apply(point.lon, point.lat);
  if (uv == null || !uv[0].isFinite || !uv[1].isFinite) {
    return PitchDisplayPoint._(point, PitchLocation.unavailable, null, null);
  }
  final [x, y] = uv;
  const tolerance = 1e-8;
  if (x < -tolerance ||
      x > 1 + tolerance ||
      y < -tolerance ||
      y > 1 + tolerance) {
    return PitchDisplayPoint._(point, PitchLocation.outside, x, y);
  }
  return PitchDisplayPoint._(
    point,
    PitchLocation.inside,
    x.clamp(0.0, 1.0),
    y.clamp(0.0, 1.0),
  );
}
