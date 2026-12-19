import 'dart:math' as math;

/// Exponential Moving Average with factor [alpha] (0 < alpha <= 1).
List<double> ema(List<double> values, double alpha) {
  final out = List<double>.filled(values.length, 0);
  if (values.isEmpty) return out;
  out[0] = values[0];
  for (var i = 1; i < values.length; i++) {
    out[i] = alpha * values[i] + (1 - alpha) * out[i - 1];
  }
  return out;
}

/// Replaces values at flagged indexes with linear interpolation between the
/// nearest unflagged neighbors. Leading/trailing flagged values copy the
/// nearest valid neighbor.
List<double> interpolateFlagged(List<double> values, List<bool> outlier) {
  final out = List<double>.from(values);
  final n = values.length;
  for (var i = 0; i < n; i++) {
    if (!outlier[i]) continue;
    var prev = i - 1;
    while (prev >= 0 && outlier[prev]) {
      prev--;
    }
    var next = i + 1;
    while (next < n && outlier[next]) {
      next++;
    }
    if (prev >= 0 && next < n) {
      final t = (i - prev) / (next - prev);
      out[i] = values[prev] + (values[next] - values[prev]) * t;
    } else if (prev >= 0) {
      out[i] = values[prev];
    } else if (next < n) {
      out[i] = values[next];
    }
  }
  return out;
}

/// Convenience: median of a list of numbers.
double median(List<double> values) {
  if (values.isEmpty) return 0;
  final sorted = List<double>.from(values)..sort();
  final mid = sorted.length ~/ 2;
  return sorted.length.isOdd
      ? sorted[mid]
      : (sorted[mid - 1] + sorted[mid]) / 2;
}

double degreesToRadians(double deg) => deg * math.pi / 180.0;
