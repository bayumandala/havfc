import 'dart:math' as math;

import '../../core/constants/defaults.dart';
import '../../core/utils/smoothing.dart';
import '../models/match_metrics.dart';
import '../models/track_point.dart';

class AnalyticsConfig {
  final double sprintThresholdKmh;
  final double maxHr;

  const AnalyticsConfig({
    this.sprintThresholdKmh = Defaults.defaultSprintThresholdKmh,
    this.maxHr = Defaults.defaultMaxHr,
  });
}

class _SprintSegment {
  final int startIdx;
  final int endIdx;
  final double distanceM;

  const _SprintSegment(this.startIdx, this.endIdx, this.distanceM);
}

/// Computes speed/HR zones, sprints, work rate, half splits and stamina drop
/// (spec sections 3.3, 3.4). Pure Dart.
class AnalyticsEngine {
  static MatchMetrics compute(
    List<TrackPoint> points,
    SplitConfig splits, {
    AnalyticsConfig config = const AnalyticsConfig(),
  }) {
    if (points.isEmpty) return _emptyMetrics();

    final n = points.length;
    final dt = List<double>.filled(n, 0);
    final distStep = List<double>.filled(n, 0);
    final rawDts = <double>[];
    for (var i = 0; i < n - 1; i++) {
      final d = points[i + 1].t - points[i].t;
      dt[i] = d > 0 ? d : 0;
      if (dt[i] > 0) rawDts.add(dt[i]);
      final step = points[i + 1].distanceM - points[i].distanceM;
      distStep[i] = step > 0 ? step : 0;
    }
    final lastDt = rawDts.isEmpty ? 1.0 : math.max(0.1, median(rawDts));
    dt[n - 1] = lastDt;

    bool inHalf1(int i) => points[i].t < splits.firstHalfEndSec;
    bool inHalf2(int i) => points[i].t >= splits.secondHalfStartSec;
    bool active(int i) => inHalf1(i) || inHalf2(i);

    final speedDist = {for (final k in SpeedZones.keys) k: 0.0};
    final speedTime = {for (final k in SpeedZones.keys) k: 0.0};
    final hrTime = {for (final k in HrZones.keys) k: 0.0};

    var activeDuration = 0.0;
    var activeDistance = 0.0;
    var topSpeed = 0.0;
    var hrSum = 0.0;
    var hrCount = 0;
    double? maxHr;

    for (var i = 0; i < n; i++) {
      if (!active(i)) continue;
      final kmh = points[i].speedMs * 3.6;
      final zi = SpeedZones.zoneIndex(
        kmh,
        sprintThresholdKmh: config.sprintThresholdKmh,
      );
      speedDist[SpeedZones.keys[zi]] =
          speedDist[SpeedZones.keys[zi]]! + distStep[i];
      speedTime[SpeedZones.keys[zi]] = speedTime[SpeedZones.keys[zi]]! + dt[i];
      activeDuration += dt[i];
      activeDistance += distStep[i];
      if (kmh > topSpeed) topSpeed = kmh;
      final hr = points[i].hr;
      if (hr != null) {
        final hzi = HrZones.zoneIndex(hr, config.maxHr);
        hrTime[HrZones.keys[hzi]] = hrTime[HrZones.keys[hzi]]! + dt[i];
        hrSum += hr;
        hrCount++;
        if (maxHr == null || hr > maxHr) maxHr = hr;
      }
    }

    // Sprint segments: speed >= threshold sustained >= 1.5 s.
    final sprintSegments = <_SprintSegment>[];
    int? segStart;
    for (var i = 0; i <= n; i++) {
      final isCandidate =
          i < n &&
          active(i) &&
          points[i].speedMs * 3.6 >= config.sprintThresholdKmh;
      final continues =
          isCandidate &&
          (segStart == null || points[i].t - points[i - 1].t <= 3.0);
      if (continues) {
        segStart ??= i;
        continue;
      }
      if (segStart != null) {
        final start = segStart;
        final end = i - 1;
        final duration = points[end].t - points[start].t + dt[end];
        if (duration >= Defaults.sprintMinDurationSec) {
          final dist = points[end].distanceM - points[start].distanceM;
          sprintSegments.add(_SprintSegment(start, end, dist));
        }
        segStart = null;
      }
      if (isCandidate) segStart = i;
    }

    var sprintCount = 0;
    var sprintDistance = 0.0;
    for (final s in sprintSegments) {
      sprintCount++;
      sprintDistance += s.distanceM;
    }

    HalfMetrics half(bool isFirst) {
      var dist = 0.0, dur = 0.0, top = 0.0, hsrDist = 0.0;
      var hSum = 0.0;
      var hCount = 0;
      var hSprints = 0;
      for (var i = 0; i < n; i++) {
        final member = isFirst ? inHalf1(i) : inHalf2(i);
        if (!member) continue;
        dur += dt[i];
        dist += distStep[i];
        final kmh = points[i].speedMs * 3.6;
        if (kmh > top) top = kmh;
        final zi = SpeedZones.zoneIndex(
          kmh,
          sprintThresholdKmh: config.sprintThresholdKmh,
        );
        if (zi >= 3) hsrDist += distStep[i];
        final hr = points[i].hr;
        if (hr != null) {
          hSum += hr;
          hCount++;
        }
      }
      for (final s in sprintSegments) {
        if (isFirst ? inHalf1(s.startIdx) : inHalf2(s.startIdx)) hSprints++;
      }
      final minutes = dur / 60.0;
      return HalfMetrics(
        distanceM: dist,
        durationSec: dur,
        workRateMpm: minutes > 0 ? dist / minutes : 0,
        hsrDistanceM: hsrDist,
        sprintCount: hSprints,
        topSpeedKmh: top,
        avgHr: hCount > 0 ? hSum / hCount : null,
      );
    }

    final h1 = half(true);
    final h2 = half(false);
    double pct(double base, double now) =>
        base > 0 ? ((now - base) / base) * 100.0 : 0.0;

    double? avgX, avgY;
    final pitched = points.where((p) => p.x != null && p.y != null).toList();
    if (pitched.isNotEmpty) {
      avgX = pitched.map((p) => p.x!).reduce((a, b) => a + b) / pitched.length;
      avgY = pitched.map((p) => p.y!).reduce((a, b) => a + b) / pitched.length;
    }

    return MatchMetrics(
      totalDistanceM: points.last.distanceM,
      topSpeedKmh: topSpeed,
      avgSpeedKmh: activeDuration > 0
          ? activeDistance / activeDuration * 3.6
          : 0,
      sprintCount: sprintCount,
      sprintDistanceM: sprintDistance,
      avgHr: hrCount > 0 ? hrSum / hrCount : null,
      maxHr: maxHr,
      workRateMpm: activeDuration > 0
          ? activeDistance / (activeDuration / 60.0)
          : 0,
      activeDurationSec: activeDuration,
      speedZoneDistanceM: speedDist,
      speedZoneTimeSec: speedTime,
      hrZoneTimeSec: hrTime,
      half1: h1,
      half2: h2,
      workRateDropPct: pct(h1.workRateMpm, h2.workRateMpm),
      hsrDropPct: pct(h1.hsrDistanceM, h2.hsrDistanceM),
      avgX: avgX,
      avgY: avgY,
    );
  }

  static MatchMetrics _emptyMetrics() {
    final emptyHalf = const HalfMetrics(
      distanceM: 0,
      durationSec: 0,
      workRateMpm: 0,
      hsrDistanceM: 0,
      sprintCount: 0,
      topSpeedKmh: 0,
    );
    return MatchMetrics(
      totalDistanceM: 0,
      topSpeedKmh: 0,
      avgSpeedKmh: 0,
      sprintCount: 0,
      sprintDistanceM: 0,
      workRateMpm: 0,
      activeDurationSec: 0,
      speedZoneDistanceM: {for (final k in SpeedZones.keys) k: 0.0},
      speedZoneTimeSec: {for (final k in SpeedZones.keys) k: 0.0},
      hrZoneTimeSec: {for (final k in HrZones.keys) k: 0.0},
      half1: emptyHalf,
      half2: emptyHalf,
      workRateDropPct: 0,
      hsrDropPct: 0,
    );
  }
}
