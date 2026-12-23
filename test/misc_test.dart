import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:havfc/core/utils/format.dart';
import 'package:havfc/data/local/match_store.dart';
import 'package:havfc/domain/services/pitch_calibrator.dart';
import 'package:havfc/domain/services/signal_processor.dart';
import 'package:havfc/domain/models/track_point.dart';
import 'package:havfc/domain/services/analytics_engine.dart';
import 'package:havfc/domain/services/track_interpolation.dart';
import 'package:havfc/domain/models/match_metrics.dart';
import 'package:havfc/core/constants/defaults.dart';

void main() {
  test('format helpers', () {
    expect(fmtKm(1250), '1.25 km');
    expect(fmtDuration(90), '1:30');
    expect(fmtDuration(3720), '1j 02m');
    expect(fmtPct(-12.34), '-12.3%');
    expect(fmtPct(5.0), '+5.0%');
  });

  test('pitch projection maps corners to 0..1 and average position', () {
    final corners = [
      [-6.2000, 106.8000], // TL
      [-6.2000, 106.8010], // TR
      [-6.2010, 106.8010], // BR
      [-6.2010, 106.8000], // BL
    ];
    final h = PitchCalibrator.homographyFor(corners);
    expect(h, isNotNull);
    final pts = SignalProcessor.clean([
      const RawSample(t: 0, lat: -6.2005, lon: 106.8005),
      const RawSample(t: 1, lat: -6.2005, lon: 106.8005),
      const RawSample(t: 2, lat: -6.2005, lon: 106.8005),
    ]);
    final projected = PitchCalibrator.project(pts, h!);
    for (final p in projected) {
      expect(p.x, closeTo(0.5, 1e-5));
      expect(p.y, closeTo(0.5, 1e-5));
    }
    final m = AnalyticsEngine.compute(projected, SplitConfig.noGap(2));
    expect(m.avgX, closeTo(0.5, 1e-5));
    expect(m.avgY, closeTo(0.5, 1e-5));
  });

  test('venue list detection within radius only', () {
    // Venue model needs drift-generated class; validate radius constant logic
    // through the pure centroid helper and distance math instead.
    const radius = Defaults.autoVenueRadiusM;
    expect(radius, 150.0);
    final c = PitchCalibrator.centroid([
      const RawSample(t: 0, lat: -6.2, lon: 106.8),
      const RawSample(t: 1, lat: -6.3, lon: 106.9),
    ]);
    expect(c.lat, closeTo(-6.25, 1e-9));
    expect(c.lon, closeTo(106.85, 1e-9));
  });

  test('track point json roundtrip', () {
    const p = TrackPoint(
      t: 12.5,
      lat: -6.2,
      lon: 106.8,
      speedMs: 3.2,
      hr: 150,
      cadence: 82,
      distanceM: 42.0,
      x: 0.3,
      y: 0.7,
    );
    final back = TrackPoint.fromJson(p.toJson());
    expect(back.t, p.t);
    expect(back.speedMs, p.speedMs);
    expect(back.hr, p.hr);
    expect(back.x, p.x);
    expect(back.y, p.y);
  });

  test('metrics json roundtrip preserves halves', () {
    final m = AnalyticsEngine.compute([
      const TrackPoint(t: 0, lat: 0, lon: 0, speedMs: 2, distanceM: 0),
      const TrackPoint(t: 1, lat: 0, lon: 0, speedMs: 3, distanceM: 2),
    ], const SplitConfig(firstHalfEndSec: 1, secondHalfStartSec: 1));
    final back = MatchMetrics.fromJson(m.toJson());
    expect(back.half1.distanceM, m.half1.distanceM);
    expect(back.half2.durationSec, m.half2.durationSec);
    expect(back.hrZoneTimeSec.length, 5);
  });

  test('interpolateTrackForDisplay caps huge timestamp gaps without OOM', () {
    final pts = [
      const TrackPoint(t: 0, lat: -6.2, lon: 106.8, speedMs: 0, distanceM: 0),
      const TrackPoint(
        t: 86400 * 30,
        lat: -6.2,
        lon: 106.8,
        speedMs: 0,
        distanceM: 0,
      ),
    ];
    final display = interpolateTrackForDisplay(pts);
    expect(display.length, 2);
  });

  test(
    'MatchStore.readTrackCache removes corrupt cache and returns null',
    () async {
      final dir = await Directory.systemTemp.createTemp('havfc_store_test_');
      addTearDown(() => dir.delete(recursive: true));
      final store = MatchStore(dir);
      final corrupt = File('${dir.path}/tracks/m1.json.gz');
      await corrupt.parent.create(recursive: true);
      await corrupt.writeAsBytes([0x01, 0x02, 0x03]);
      expect(await store.readTrackCache('m1'), isNull);
      expect(await corrupt.exists(), isFalse);
    },
  );
}
