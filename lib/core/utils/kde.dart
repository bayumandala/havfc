import 'dart:math' as math;

/// Kernel Density Estimation on a [cols] x [rows] grid (spec section 3.5).
/// Returns rows*cols values normalized to [0, 1], row-major.
List<double> kdeGrid(
  List<List<double>> points, // normalized [x, y] in [0, 1]
  int cols,
  int rows, {
  double sigmaCells = 1.8,
  int maxSamples = 2500,
}) {
  final grid = List<double>.filled(cols * rows, 0);
  if (points.isEmpty) return grid;
  final stride = math.max(1, (points.length / maxSamples).ceil());
  final denom = 2 * sigmaCells * sigmaCells;
  final radius = (sigmaCells * 3).ceil();

  for (var i = 0; i < points.length; i += stride) {
    final cx = points[i][0] * (cols - 1);
    final cy = points[i][1] * (rows - 1);
    final x0 = math.max(0, (cx - radius).floor());
    final x1 = math.min(cols - 1, (cx + radius).ceil());
    final y0 = math.max(0, (cy - radius).floor());
    final y1 = math.min(rows - 1, (cy + radius).ceil());
    for (var y = y0; y <= y1; y++) {
      for (var x = x0; x <= x1; x++) {
        final dx = x - cx, dy = y - cy;
        grid[y * cols + x] += math.exp(-(dx * dx + dy * dy) / denom);
      }
    }
  }

  var maxVal = 0.0;
  for (final v in grid) {
    if (v > maxVal) maxVal = v;
  }
  if (maxVal <= 0) return grid;
  for (var i = 0; i < grid.length; i++) {
    grid[i] /= maxVal;
  }
  return grid;
}
