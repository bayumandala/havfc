// 2D homography from 4 point correspondences (spec section 3.2).

class Homography {
  Homography(this.m);

  /// Row-major 3x3 matrix.
  final List<double> m;

  static Homography? fromCorrespondences(
    List<List<double>> src, // 4 x [x, y]
    List<List<double>> dst, // 4 x [u, v]
  ) {
    if (src.length != 4 || dst.length != 4) return null;
    // Solve A * h = b, 8 unknowns: h00 h01 h02 h10 h11 h12 h20 h21 (h22 = 1).
    final a = List.generate(8, (_) => List<double>.filled(9, 0));
    for (var i = 0; i < 4; i++) {
      final x = src[i][0], y = src[i][1];
      final u = dst[i][0], v = dst[i][1];
      a[2 * i] = [x, y, 1, 0, 0, 0, -u * x, -u * y, u];
      a[2 * i + 1] = [0, 0, 0, x, y, 1, -v * x, -v * y, v];
    }
    final h = _solve(a);
    if (h == null) return null;
    return Homography([h[0], h[1], h[2], h[3], h[4], h[5], h[6], h[7], 1.0]);
  }

  /// Maps (x, y) through the homography. Returns null when w ~ 0.
  List<double>? apply(double x, double y) {
    final w = m[6] * x + m[7] * y + m[8];
    if (w.abs() < 1e-12) return null;
    return [
      (m[0] * x + m[1] * y + m[2]) / w,
      (m[3] * x + m[4] * y + m[5]) / w,
    ];
  }

  Map<String, dynamic> toJson() => {'m': m};
}

/// Gaussian elimination with partial pivoting. [aug] is n x (n+1).
List<double>? _solve(List<List<double>> aug) {
  final n = aug.length;
  for (var col = 0; col < n; col++) {
    var pivot = col;
    for (var r = col + 1; r < n; r++) {
      if (aug[r][col].abs() > aug[pivot][col].abs()) pivot = r;
    }
    if (aug[pivot][col].abs() < 1e-12) return null;
    final tmp = aug[col];
    aug[col] = aug[pivot];
    aug[pivot] = tmp;
    final p = aug[col][col];
    for (var c = col; c <= n; c++) {
      aug[col][c] /= p;
    }
    for (var r = 0; r < n; r++) {
      if (r == col) continue;
      final factor = aug[r][col];
      if (factor == 0) continue;
      for (var c = col; c <= n; c++) {
        aug[r][c] -= factor * aug[col][c];
      }
    }
  }
  return List.generate(n, (i) => aug[i][n]);
}
