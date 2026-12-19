class HalfMetrics {
  final double distanceM;
  final double durationSec;
  final double workRateMpm;
  final double hsrDistanceM; // HSR + sprint distance
  final int sprintCount;
  final double topSpeedKmh;
  final double? avgHr;

  const HalfMetrics({
    required this.distanceM,
    required this.durationSec,
    required this.workRateMpm,
    required this.hsrDistanceM,
    required this.sprintCount,
    required this.topSpeedKmh,
    this.avgHr,
  });

  Map<String, dynamic> toJson() => {
        'distanceM': distanceM,
        'durationSec': durationSec,
        'workRateMpm': workRateMpm,
        'hsrDistanceM': hsrDistanceM,
        'sprintCount': sprintCount,
        'topSpeedKmh': topSpeedKmh,
        'avgHr': avgHr,
      };

  factory HalfMetrics.fromJson(Map<String, dynamic> j) => HalfMetrics(
        distanceM: (j['distanceM'] as num).toDouble(),
        durationSec: (j['durationSec'] as num).toDouble(),
        workRateMpm: (j['workRateMpm'] as num).toDouble(),
        hsrDistanceM: (j['hsrDistanceM'] as num).toDouble(),
        sprintCount: (j['sprintCount'] as num).toInt(),
        topSpeedKmh: (j['topSpeedKmh'] as num).toDouble(),
        avgHr: (j['avgHr'] as num?)?.toDouble(),
      );
}

/// Half-time configuration in seconds from session start.
/// Active time excludes the gap [firstHalfEndSec, secondHalfStartSec).
class SplitConfig {
  final double firstHalfEndSec;
  final double secondHalfStartSec;

  const SplitConfig({
    required this.firstHalfEndSec,
    required this.secondHalfStartSec,
  });

  Map<String, dynamic> toJson() => {
        'firstHalfEnd': firstHalfEndSec,
        'secondHalfStart': secondHalfStartSec,
      };

  factory SplitConfig.fromJson(Map<String, dynamic> j) => SplitConfig(
        firstHalfEndSec: (j['firstHalfEnd'] as num).toDouble(),
        secondHalfStartSec: (j['secondHalfStart'] as num).toDouble(),
      );

  factory SplitConfig.noGap(double totalDurationSec) {
    final mid = totalDurationSec / 2;
    return SplitConfig(firstHalfEndSec: mid, secondHalfStartSec: mid);
  }
}

class MatchMetrics {
  final double totalDistanceM;
  final double topSpeedKmh;
  final double avgSpeedKmh;
  final int sprintCount;
  final double sprintDistanceM;
  final double? avgHr;
  final double? maxHr;
  final double workRateMpm;
  final double activeDurationSec;
  final Map<String, double> speedZoneDistanceM;
  final Map<String, double> speedZoneTimeSec;
  final Map<String, double> hrZoneTimeSec;
  final HalfMetrics half1;
  final HalfMetrics half2;

  /// Percent change half2 vs half1. Negative means a drop.
  final double workRateDropPct;
  final double hsrDropPct;
  final double? avgX;
  final double? avgY;

  const MatchMetrics({
    required this.totalDistanceM,
    required this.topSpeedKmh,
    required this.avgSpeedKmh,
    required this.sprintCount,
    required this.sprintDistanceM,
    this.avgHr,
    this.maxHr,
    required this.workRateMpm,
    required this.activeDurationSec,
    required this.speedZoneDistanceM,
    required this.speedZoneTimeSec,
    required this.hrZoneTimeSec,
    required this.half1,
    required this.half2,
    required this.workRateDropPct,
    required this.hsrDropPct,
    this.avgX,
    this.avgY,
  });

  Map<String, dynamic> toJson() => {
        'totalDistanceM': totalDistanceM,
        'topSpeedKmh': topSpeedKmh,
        'avgSpeedKmh': avgSpeedKmh,
        'sprintCount': sprintCount,
        'sprintDistanceM': sprintDistanceM,
        'avgHr': avgHr,
        'maxHr': maxHr,
        'workRateMpm': workRateMpm,
        'activeDurationSec': activeDurationSec,
        'speedZoneDistanceM': speedZoneDistanceM,
        'speedZoneTimeSec': speedZoneTimeSec,
        'hrZoneTimeSec': hrZoneTimeSec,
        'half1': half1.toJson(),
        'half2': half2.toJson(),
        'workRateDropPct': workRateDropPct,
        'hsrDropPct': hsrDropPct,
        'avgX': avgX,
        'avgY': avgY,
      };

  factory MatchMetrics.fromJson(Map<String, dynamic> j) => MatchMetrics(
        totalDistanceM: (j['totalDistanceM'] as num).toDouble(),
        topSpeedKmh: (j['topSpeedKmh'] as num).toDouble(),
        avgSpeedKmh: (j['avgSpeedKmh'] as num).toDouble(),
        sprintCount: (j['sprintCount'] as num).toInt(),
        sprintDistanceM: (j['sprintDistanceM'] as num).toDouble(),
        avgHr: (j['avgHr'] as num?)?.toDouble(),
        maxHr: (j['maxHr'] as num?)?.toDouble(),
        workRateMpm: (j['workRateMpm'] as num).toDouble(),
        activeDurationSec: (j['activeDurationSec'] as num).toDouble(),
        speedZoneDistanceM: _doubleMap(j['speedZoneDistanceM']),
        speedZoneTimeSec: _doubleMap(j['speedZoneTimeSec']),
        hrZoneTimeSec: _doubleMap(j['hrZoneTimeSec']),
        half1: HalfMetrics.fromJson(j['half1'] as Map<String, dynamic>),
        half2: HalfMetrics.fromJson(j['half2'] as Map<String, dynamic>),
        workRateDropPct: (j['workRateDropPct'] as num).toDouble(),
        hsrDropPct: (j['hsrDropPct'] as num).toDouble(),
        avgX: (j['avgX'] as num?)?.toDouble(),
        avgY: (j['avgY'] as num?)?.toDouble(),
      );

  static Map<String, double> _doubleMap(dynamic raw) =>
      (raw as Map<String, dynamic>).map(
        (k, v) => MapEntry(k, (v as num).toDouble()),
      );
}
