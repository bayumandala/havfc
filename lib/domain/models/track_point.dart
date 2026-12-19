/// Raw telemetry sample straight from a parser (before signal cleaning).
class RawSample {
  final double t; // seconds from session start
  final double lat;
  final double lon;
  final double? speedMs;
  final double? hr;
  final double? cadence;
  final double? distanceM;

  const RawSample({
    required this.t,
    required this.lat,
    required this.lon,
    this.speedMs,
    this.hr,
    this.cadence,
    this.distanceM,
  });
}

/// Result of parsing a .FIT or .GPX file.
class ParsedTelemetry {
  final DateTime startTime;
  final List<RawSample> samples;

  /// Candidate half-time boundaries (seconds from start) derived from FIT laps.
  final List<double> lapBoundariesSec;
  final String sourceFormat; // 'fit' | 'gpx'

  const ParsedTelemetry({
    required this.startTime,
    required this.samples,
    this.lapBoundariesSec = const [],
    required this.sourceFormat,
  });
}

/// Cleaned GPS track point used everywhere downstream.
class TrackPoint {
  final double t; // seconds from start
  final double lat;
  final double lon;
  final double speedMs; // EMA-smoothed
  final double? hr;
  final double? cadence;
  final double distanceM; // cumulative
  final double? x; // normalized pitch x in [0,1] (when venue applied)
  final double? y;

  const TrackPoint({
    required this.t,
    required this.lat,
    required this.lon,
    required this.speedMs,
    this.hr,
    this.cadence,
    required this.distanceM,
    this.x,
    this.y,
  });

  double get speedKmh => speedMs * 3.6;

  TrackPoint withPitch(double px, double py) => TrackPoint(
        t: t,
        lat: lat,
        lon: lon,
        speedMs: speedMs,
        hr: hr,
        cadence: cadence,
        distanceM: distanceM,
        x: px,
        y: py,
      );

  Map<String, dynamic> toJson() => {
        't': t,
        'lat': lat,
        'lon': lon,
        'speedMs': speedMs,
        if (hr != null) 'hr': hr,
        if (cadence != null) 'cadence': cadence,
        'distanceM': distanceM,
        if (x != null) 'x': x,
        if (y != null) 'y': y,
      };

  factory TrackPoint.fromJson(Map<String, dynamic> j) => TrackPoint(
        t: (j['t'] as num).toDouble(),
        lat: (j['lat'] as num).toDouble(),
        lon: (j['lon'] as num).toDouble(),
        speedMs: (j['speedMs'] as num).toDouble(),
        hr: (j['hr'] as num?)?.toDouble(),
        cadence: (j['cadence'] as num?)?.toDouble(),
        distanceM: (j['distanceM'] as num).toDouble(),
        x: (j['x'] as num?)?.toDouble(),
        y: (j['y'] as num?)?.toDouble(),
      );
}
