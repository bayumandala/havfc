import '../models/track_point.dart';

/// A position for rendering only. Observations are stored as [TrackPoint].
class DisplayTrackPoint {
  final double t;
  final double lat;
  final double lon;
  final double? x;
  final double? y;
  final bool isEstimated;

  const DisplayTrackPoint({
    required this.t,
    required this.lat,
    required this.lon,
    required this.isEstimated,
    this.x,
    this.y,
  });
}

/// Fills gaps in the display timeline without changing any source points.
List<DisplayTrackPoint> interpolateTrackForDisplay(List<TrackPoint> points) {
  const intervalSec = 5;
  const maxGapSec = 3600;
  if (points.any((point) => !point.t.isFinite)) {
    throw ArgumentError('Display track timestamps must be finite.');
  }

  final ordered = _chronological(points);
  final displayPoints = <DisplayTrackPoint>[];
  for (var i = 0; i < ordered.length; i++) {
    final point = ordered[i];
    displayPoints.add(
      DisplayTrackPoint(
        t: point.t,
        lat: point.lat,
        lon: point.lon,
        x: point.x,
        y: point.y,
        isEstimated: false,
      ),
    );
    if (i + 1 == ordered.length) continue;

    final next = ordered[i + 1];
    final gap = next.t - point.t;
    if (gap > maxGapSec) continue;
    final hasProjection =
        point.x != null && point.y != null && next.x != null && next.y != null;
    for (var offset = intervalSec; offset < gap; offset += intervalSec) {
      final fraction = offset / gap;
      displayPoints.add(
        DisplayTrackPoint(
          t: point.t + offset,
          lat: _lerp(point.lat, next.lat, fraction),
          lon: _lerp(point.lon, next.lon, fraction),
          x: hasProjection ? _lerp(point.x!, next.x!, fraction) : null,
          y: hasProjection ? _lerp(point.y!, next.y!, fraction) : null,
          isEstimated: true,
        ),
      );
    }
  }
  return List.unmodifiable(displayPoints);
}

double _lerp(double start, double end, double fraction) =>
    start + (end - start) * fraction;

/// Original cached telemetry ordered by session time for replay scrubbing.
class ReplayTelemetry {
  final List<TrackPoint> _points;

  ReplayTelemetry(List<TrackPoint> points) : _points = _chronological(points);

  /// Latest source sample at or before [t], regardless of projection.
  TrackPoint? at(double t) {
    var low = 0;
    var high = _points.length;
    while (low < high) {
      final middle = (low + high) ~/ 2;
      if (_points[middle].t <= t) {
        low = middle + 1;
      } else {
        high = middle;
      }
    }
    return low == 0 ? null : _points[low - 1];
  }
}

List<TrackPoint> _chronological(List<TrackPoint> points) {
  final ordered = points.indexed.toList()
    ..sort((a, b) {
      final byTime = a.$2.t.compareTo(b.$2.t);
      return byTime != 0 ? byTime : a.$1.compareTo(b.$1);
    });
  return [for (final entry in ordered) entry.$2];
}
