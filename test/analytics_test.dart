import 'package:flutter_test/flutter_test.dart';
import 'package:havfc/domain/models/match_metrics.dart';
import 'package:havfc/domain/models/track_point.dart';
import 'package:havfc/domain/services/analytics_engine.dart';

/// Builds 1 Hz points with cumulative distance from the given m/s speeds.
List<TrackPoint> _track(List<double> speedsMs, {List<double>? hr}) {
  var dist = 0.0;
  final pts = <TrackPoint>[];
  for (var i = 0; i < speedsMs.length; i++) {
    if (i > 0) dist += speedsMs[i - 1]; // 1 s interval
    pts.add(
      TrackPoint(
        t: i.toDouble(),
        lat: -6.2,
        lon: 106.8 + dist * 1e-5,
        speedMs: speedsMs[i],
        hr: hr == null ? null : hr[i],
        distanceM: dist,
        x: 0.2 + 0.1 * (i % 5),
        y: 0.5,
      ),
    );
  }
  return pts;
}

void main() {
  test('zones classify speeds per spec', () {
    final m = AnalyticsEngine.compute(
      // 3.6, 10.8, 18.0, 21.6, 28.8 km/h (trailing sample gives the last interval)
      _track([1.0, 3.0, 5.0, 6.0, 8.0, 1.0]),
      const SplitConfig(firstHalfEndSec: 2.5, secondHalfStartSec: 2.5),
    );
    expect(m.speedZoneDistanceM['walking'], closeTo(1.0, 1e-9));
    expect(m.speedZoneDistanceM['jogging'], closeTo(3.0, 1e-9));
    expect(m.speedZoneDistanceM['running'], closeTo(5.0, 1e-9));
    expect(m.speedZoneDistanceM['hsr'], closeTo(6.0, 1e-9));
    expect(m.speedZoneDistanceM['sprint'], closeTo(8.0, 1e-9));
    // Only one sample above sprint threshold -> 1 s < 1.5 s minimum.
    expect(m.sprintCount, 0);
  });

  test('sprint requires >=1.5s sustained and counts segments', () {
    // 8 m/s = 28.8 km/h. Three samples => duration 2s (>=1.5) => 1 sprint.
    final m = AnalyticsEngine.compute(
      _track([2.0, 8.0, 8.0, 8.0, 2.0]),
      const SplitConfig(firstHalfEndSec: 2.5, secondHalfStartSec: 2.5),
    );
    expect(m.sprintCount, 1);
    expect(m.topSpeedKmh, closeTo(28.8, 1e-9));
    expect(m.sprintDistanceM, closeTo(16.0, 1e-9));
  });

  test('sprint right after >3s gap starts a new segment instead of dropping first sample', () {
    final pts = [
      const TrackPoint(t: 0, lat: -6.2, lon: 106.8, speedMs: 8.0, distanceM: 0),
      const TrackPoint(t: 1, lat: -6.2, lon: 106.8, speedMs: 8.0, distanceM: 8),
      // 5s gap (> 3.0s) directly into another 2-sample sprint (t=6..7, dur=2s >= 1.5s)
      const TrackPoint(
        t: 6,
        lat: -6.2,
        lon: 106.8,
        speedMs: 8.0,
        distanceM: 16,
      ),
      const TrackPoint(
        t: 7,
        lat: -6.2,
        lon: 106.8,
        speedMs: 8.0,
        distanceM: 24,
      ),
    ];
    final m = AnalyticsEngine.compute(
      pts,
      const SplitConfig(firstHalfEndSec: 10, secondHalfStartSec: 10),
    );
    expect(m.sprintCount, 2);
  });

  test('single sprint sample is not counted', () {
    final m = AnalyticsEngine.compute(
      _track([2.0, 8.0, 2.0]),
      const SplitConfig(firstHalfEndSec: 1.5, secondHalfStartSec: 1.5),
    );
    expect(m.sprintCount, 0);
  });

  test('work rate excludes half-time gap and computes drops', () {
    // 10 samples at 1 m/s; split gap between t=2 and t=5 (samples 2,3,4 gap).
    final pts = _track(List.filled(10, 1.0));
    final m = AnalyticsEngine.compute(
      pts,
      const SplitConfig(firstHalfEndSec: 2.0, secondHalfStartSec: 5.0),
    );
    // Half 1: samples 0,1 => 2 m over 2 s = 60 m/min.
    // Half 2: samples 5..9 => distance steps 5..9 (4 step distance counted inside half + last 0)
    // Duration counts dt for samples 5..9 = 4*1 + lastDt(1) = 5 s
    expect(m.half1.workRateMpm, closeTo(60.0, 1e-6));
    expect(m.half2.durationSec, closeTo(5.0, 1e-6));
    // Total active duration = 2 + 5 = 7 s, excludes the 3 s gap.
    expect(m.activeDurationSec, closeTo(7.0, 1e-6));
    // Half 2 distance counted from steps at i=5..8 (steps at i=9 zero) = 4 m.
    expect(m.half2.distanceM, closeTo(4.0, 1e-6));
    expect(m.workRateDropPct, closeTo(((4 / 5 * 60) - 60) / 60 * 100, 1e-6));
  });

  test('HR zones and averages', () {
    final hr = [100.0, 130.0, 145.0, 160.0, 185.0]; // max 190
    final m = AnalyticsEngine.compute(
      _track([1, 1, 1, 1, 1], hr: hr),
      const SplitConfig(firstHalfEndSec: 2.5, secondHalfStartSec: 2.5),
      config: const AnalyticsConfig(maxHr: 190),
    );
    expect(m.hrZoneTimeSec['z1'], closeTo(1.0, 1e-9)); // 100/190 < 60%
    expect(m.hrZoneTimeSec['z2'], closeTo(1.0, 1e-9)); // 130/190 ~ 68%
    expect(m.hrZoneTimeSec['z3'], closeTo(1.0, 1e-9)); // 145/190 ~ 76%
    expect(m.hrZoneTimeSec['z4'], closeTo(1.0, 1e-9)); // 160/190 ~ 84%
    expect(m.hrZoneTimeSec['z5'], closeTo(1.0, 1e-9)); // 185/190 ~ 97%
    expect(m.maxHr, 185);
    expect(m.avgHr, closeTo(144.0, 1e-9));
  });

  test('custom sprint threshold changes classification', () {
    final m = AnalyticsEngine.compute(
      _track([6.0, 6.0, 6.0]), // 21.6 km/h
      const SplitConfig(firstHalfEndSec: 1.5, secondHalfStartSec: 1.5),
      config: const AnalyticsConfig(sprintThresholdKmh: 21.0),
    );
    expect(m.sprintCount, 1);
    expect(m.speedZoneDistanceM['sprint'], closeTo(12.0, 1e-9));
  });

  test('metrics JSON roundtrip', () {
    final m = AnalyticsEngine.compute(
      _track([1, 5, 8]),
      const SplitConfig(firstHalfEndSec: 1.0, secondHalfStartSec: 2.0),
    );
    final back = MatchMetrics.fromJson(m.toJson());
    expect(back.totalDistanceM, m.totalDistanceM);
    expect(back.half1.workRateMpm, m.half1.workRateMpm);
    expect(back.speedZoneDistanceM['sprint'], m.speedZoneDistanceM['sprint']);
    expect(back.workRateDropPct, m.workRateDropPct);
  });

  test('empty points produce zeroed metrics', () {
    final m = AnalyticsEngine.compute(
      [],
      const SplitConfig(firstHalfEndSec: 0, secondHalfStartSec: 0),
    );
    expect(m.totalDistanceM, 0);
    expect(m.sprintCount, 0);
  });
}
