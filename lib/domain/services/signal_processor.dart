import '../../core/constants/defaults.dart';
import '../../core/utils/geo.dart';
import '../../core/utils/smoothing.dart';
import '../models/track_point.dart';

/// GPS signal cleaning pipeline (spec section 3.1):
/// outlier rejection → linear interpolation → distance recompute →
/// EMA smoothing on speed.
class SignalProcessor {
  static List<TrackPoint> clean(
    List<RawSample> raw, {
    double alpha = Defaults.emaAlpha,
  }) {
    if (raw.isEmpty) return [];

    final sorted = List<RawSample>.from(raw)
      ..sort((a, b) => a.t.compareTo(b.t));
    final n = sorted.length;

    final lats = [for (final s in sorted) s.lat];
    final lons = [for (final s in sorted) s.lon];
    final outlier = List<bool>.filled(n, false);

    // Outlier rejection: instant speed > 11.5 m/s or > 15 m jump within 1 s.
    // Each candidate is compared against the last accepted point so a single
    // bad fix does not poison its neighbours.
    var lastValid = 0;
    for (var i = 1; i < n; i++) {
      final gap = sorted[i].t - sorted[lastValid].t;
      if (gap <= 0) {
        outlier[i] = true;
        continue;
      }
      final step = haversineM(
        sorted[lastValid].lat,
        sorted[lastValid].lon,
        sorted[i].lat,
        sorted[i].lon,
      );
      final derivedSpeed = step / gap;
      final reportedSpeed = sorted[i].speedMs;
      final speedTooHigh =
          (reportedSpeed != null &&
              reportedSpeed > Defaults.gpsOutlierSpeedMs) ||
          derivedSpeed > Defaults.gpsOutlierSpeedMs;
      final bigJump = gap <= 1.5 && step > Defaults.gpsOutlierJumpM;
      if (speedTooHigh || bigJump) {
        outlier[i] = true;
      } else {
        lastValid = i;
      }
    }

    final cleanLat = interpolateFlagged(lats, outlier);
    final cleanLon = interpolateFlagged(lons, outlier);

    // HR: interpolate only outliers, using nearest real HR neighbors.
    final hr = List<double?>.from([for (final s in sorted) s.hr]);
    for (var i = 0; i < n; i++) {
      if (!outlier[i] || hr[i] != null) continue;
      var prev = i - 1;
      while (prev >= 0 && hr[prev] == null) {
        prev--;
      }
      var next = i + 1;
      while (next < n && hr[next] == null) {
        next++;
      }
      if (prev >= 0 && next < n) {
        final frac = (i - prev) / (next - prev);
        hr[i] = hr[prev]! + (hr[next]! - hr[prev]!) * frac;
      }
    }

    // Recompute cumulative distance from cleaned coordinates.
    final dists = List<double>.filled(n, 0);
    for (var i = 1; i < n; i++) {
      dists[i] =
          dists[i - 1] +
          haversineM(
            cleanLat[i - 1],
            cleanLon[i - 1],
            cleanLat[i],
            cleanLon[i],
          );
    }

    // Instant speed: reported when present (FIT), otherwise derived.
    final speed = List<double>.filled(n, 0);
    for (var i = 0; i < n; i++) {
      if (i > 0) {
        final gap = sorted[i].t - sorted[i - 1].t;
        final derived = gap > 0 ? (dists[i] - dists[i - 1]) / gap : 0.0;
        final reported = sorted[i].speedMs;
        speed[i] = outlier[i] ? derived : (reported ?? derived);
      }
    }
    if (n > 1) speed[0] = speed[1];
    final smoothed = ema(speed, alpha);

    return [
      for (var i = 0; i < n; i++)
        TrackPoint(
          t: sorted[i].t,
          lat: cleanLat[i],
          lon: cleanLon[i],
          speedMs: smoothed[i],
          hr: hr[i],
          cadence: sorted[i].cadence,
          distanceM: dists[i],
        ),
    ];
  }
}
