import 'package:flutter_test/flutter_test.dart';
import 'package:havfc/core/utils/homography.dart';
import 'package:havfc/domain/models/match_metrics.dart';
import 'package:havfc/domain/services/pitch_display.dart';
import 'package:havfc/domain/services/track_interpolation.dart';

void main() {
  test('pitch periods exclude the break and reverse attack in half two', () {
    const split = SplitConfig(firstHalfEndSec: 2, secondHalfStartSec: 8);
    final data = buildPitchDisplay([
      for (final time in [0, 1, 2, 4, 8, 9, 10])
        DisplayTrackPoint(
          t: time.toDouble(),
          lat: 0.5,
          lon: time < 8 ? 0.1 : 0.9,
          isEstimated: false,
        ),
    ], Homography([1, 0, 0, 0, 1, 0, 0, 0, 1]));
    expect(data.during(split, PitchPeriod.first).points.length, 3);
    expect(data.during(split, PitchPeriod.second).points.length, 3);
    final active = data.during(split, PitchPeriod.all);
    expect(active.points.length, 6);
    expect(active.distribution(split, true)['Bertahan'], 1);
    expect(active.distribution(split, false)['Menyerang'], 1);
  });
}
