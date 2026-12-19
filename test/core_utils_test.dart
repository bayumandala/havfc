import 'package:flutter_test/flutter_test.dart';
import 'package:havfc/core/utils/geo.dart';
import 'package:havfc/core/utils/homography.dart';
import 'package:havfc/core/utils/kde.dart';
import 'package:havfc/core/utils/smoothing.dart';

void main() {
  group('haversine', () {
    test('1 degree latitude ~ 111.2 km', () {
      final d = haversineM(0, 0, 1, 0);
      expect(d, closeTo(111195, 200));
    });
    test('zero distance for same point', () {
      expect(haversineM(-6.2, 106.8, -6.2, 106.8), 0);
    });
  });

  group('homography', () {
    test('maps 4 corners to unit square', () {
      // corners stored as [lat, lon]
      final corners = [
        [-6.200, 106.800], // TL
        [-6.200, 106.801], // TR
        [-6.201, 106.801], // BR
        [-6.201, 106.800], // BL
      ];
      final src = [
        for (final c in corners) [c[1], c[0]], // lon, lat
      ];
      const dst = [
        [0.0, 0.0],
        [1.0, 0.0],
        [1.0, 1.0],
        [0.0, 1.0],
      ];
      final h = Homography.fromCorrespondences(src, dst);
      expect(h, isNotNull);
      for (var i = 0; i < 4; i++) {
        final uv = h!.apply(src[i][0], src[i][1])!;
        expect(uv[0], closeTo(dst[i][0], 1e-6));
        expect(uv[1], closeTo(dst[i][1], 1e-6));
      }
      final mid = h!.apply(106.8005, -6.2005)!;
      expect(mid[0], closeTo(0.5, 1e-6));
      expect(mid[1], closeTo(0.5, 1e-6));
    });

    test('returns null for degenerate input', () {
      final h = Homography.fromCorrespondences(
        [
          [0.0, 0.0],
          [0.0, 0.0],
          [0.0, 0.0],
          [0.0, 0.0],
        ],
        [
          [0.0, 0.0],
          [0.0, 0.0],
          [0.0, 0.0],
          [0.0, 0.0],
        ],
      );
      expect(h, isNull);
    });
  });

  group('kde', () {
    test('empty points return zero grid', () {
      final grid = kdeGrid([], 10, 8);
      expect(grid.length, 80);
      expect(grid.every((v) => v == 0), isTrue);
    });

    test('peak near clustered points, normalized to 1', () {
      final pts = [
        for (var i = 0; i < 20; i++) [0.25, 0.75],
      ];
      final grid = kdeGrid(pts, 20, 12, sigmaCells: 1.5);
      expect(grid.reduce((a, b) => a > b ? a : b), closeTo(1.0, 1e-9));
      final peakIdx = grid.indexOf(grid.reduce((a, b) => a > b ? a : b));
      final peakRow = peakIdx ~/ 20, peakCol = peakIdx % 20;
      expect((peakCol - 0.25 * 19).abs(), lessThan(1.5));
      expect((peakRow - 0.75 * 11).abs(), lessThan(1.5));
      expect(grid.every((v) => v >= 0 && v <= 1.0000001), isTrue);
    });
  });

  group('smoothing', () {
    test('ema first value preserved and smooths spike', () {
      final out = ema([0, 0, 10, 0, 0], 0.5);
      expect(out.first, 0);
      expect(out[2], 5);
      expect(out[3], 2.5);
    });

    test('interpolateFlagged fills interior linearly', () {
      final out = interpolateFlagged([0, 0, 0, 10], [false, true, true, false]);
      expect(out[1], closeTo(10 / 3, 1e-9));
      expect(out[2], closeTo(20 / 3, 1e-9));
    });
  });
}
