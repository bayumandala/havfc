import 'package:flutter_test/flutter_test.dart';
import 'package:havfc/domain/models/track_point.dart';
import 'package:havfc/domain/services/signal_processor.dart';

void main() {
  test('outlier jump (>15 m in 1 s) gets interpolated out', () {
    final raw = [
      const RawSample(t: 0, lat: 0.0, lon: 0.0),
      const RawSample(t: 1, lat: 0.00001, lon: 0.0), // ~1.1 m
      const RawSample(t: 2, lat: 0.001, lon: 0.0), // ~111 m jump -> outlier
      const RawSample(t: 3, lat: 0.00003, lon: 0.0), // ~3.3 m
    ];
    final pts = SignalProcessor.clean(raw);
    expect(pts.length, 4);
    // Interpolated lat between 0.00001 and 0.00003 at index 2.
    expect(pts[2].lat, closeTo(0.00002, 1e-9));
    // Recovered speed for that point stays lower than the 11.5 m/s outlier cap
    // after EMA; raw derived speed was ~111 m/s.
    final maxSmoothed = pts
        .map((p) => p.speedMs)
        .reduce((a, b) => a > b ? a : b);
    expect(maxSmoothed, lessThan(5.0));
  });

  test('reported speed > 11.5 m/s is treated as outlier', () {
    final raw = [
      const RawSample(t: 0, lat: 0, lon: 0),
      const RawSample(t: 1, lat: 0.000005, lon: 0),
      const RawSample(t: 2, lat: 0.00001, lon: 0, speedMs: 20),
      const RawSample(t: 3, lat: 0.000015, lon: 0),
    ];
    final pts = SignalProcessor.clean(raw);
    expect(pts[2].speedMs, lessThan(11.5));
  });

  test('EMA smooths speed spike without dropping all peaks', () {
    final raw = [
      for (var i = 0; i < 6; i++)
        RawSample(
          t: i.toDouble(),
          lat: i * 0.00005,
          lon: 0,
          speedMs: i == 2 ? 8.0 : 1.0,
        ),
    ];
    final pts = SignalProcessor.clean(raw, alpha: 0.35);
    // EMA alpha 0.35: v2 = 0.35*8 + 0.65*1 = 3.45
    expect(pts[2].speedMs, closeTo(3.45, 1e-6));
    expect(pts[3].speedMs, lessThan(pts[2].speedMs));
  });

  test('cumulative distance computed from cleaned coords', () {
    final raw = [
      for (var i = 0; i < 4; i++)
        RawSample(t: i.toDouble(), lat: -6.2, lon: 106.8 + i * 0.0001),
    ];
    final pts = SignalProcessor.clean(raw);
    // 0.0001 deg lon at equator-ish (~111.2 km/deg * cos(6.2deg))
    expect(pts[1].distanceM, closeTo(11.05, 0.5));
    expect(pts.last.distanceM, closeTo(33.15, 1.5));
    expect(pts.first.distanceM, 0);
  });

  test('empty input returns empty output', () {
    expect(SignalProcessor.clean([]), isEmpty);
  });
}
