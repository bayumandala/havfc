import '../../core/constants/defaults.dart';
import '../../core/utils/homography.dart';
import '../../core/utils/kde.dart';
import 'track_interpolation.dart';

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
