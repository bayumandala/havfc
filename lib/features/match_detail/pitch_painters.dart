import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../core/constants/palette.dart';

/// Normalized heat gradient (spec section 5 palette).
Color heatColor(double v) {
  final t = v.clamp(0.0, 1.0);
  final Color base;
  if (t < 0.33) {
    base = Color.lerp(HavColors.heatLow, HavColors.heatMid, t / 0.33)!;
  } else if (t < 0.66) {
    base = Color.lerp(HavColors.heatMid, HavColors.heatHigh, (t - 0.33) / 0.33)!;
  } else {
    base = Color.lerp(HavColors.heatHigh, HavColors.heatPeak, (t - 0.66) / 0.34)!;
  }
  return base.withValues(alpha: (0.12 + 0.78 * t).clamp(0.0, 0.9));
}

void drawPitchBase(Canvas canvas, Size size) {
  canvas.drawRect(
    Offset.zero & size,
    Paint()..color = HavColors.sage,
  );
}

/// Draws standard pitch markings for a 105 x 68 m pitch scaled to [size].
void drawPitchLines(Canvas canvas, Size size) {
  final w = size.width, h = size.height;
  final line = Paint()
    ..color = HavColors.pitchLine
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.4;

  canvas.drawRect(Rect.fromLTWH(0, 0, w, h), line);
  canvas.drawLine(Offset(w / 2, 0), Offset(w / 2, h), line);
  canvas.drawCircle(Offset(w / 2, h / 2), 9.15 / 68 * h, line);

  // Penalty areas (16.5 m deep, 40.32 m wide).
  final paW = 16.5 / 105 * w;
  final paH = 40.32 / 68 * h;
  final paTop = (h - paH) / 2;
  canvas.drawRect(Rect.fromLTWH(0, paTop, paW, paH), line);
  canvas.drawRect(Rect.fromLTWH(w - paW, paTop, paW, paH), line);

  // Goal areas (5.5 m deep, 18.32 m wide).
  final gaW = 5.5 / 105 * w;
  final gaH = 18.32 / 68 * h;
  final gaTop = (h - gaH) / 2;
  canvas.drawRect(Rect.fromLTWH(0, gaTop, gaW, gaH), line);
  canvas.drawRect(Rect.fromLTWH(w - gaW, gaTop, gaW, gaH), line);

  // Penalty spots.
  final spot = Paint()..color = HavColors.pitchLine;
  canvas.drawCircle(Offset(11 / 105 * w, h / 2), 2.0, spot);
  canvas.drawCircle(Offset(w - 11 / 105 * w, h / 2), 2.0, spot);
}

class PitchHeatmapPainter extends CustomPainter {
  final List<double> grid;
  final int cols;
  final int rows;

  const PitchHeatmapPainter({
    required this.grid,
    required this.cols,
    required this.rows,
  });

  @override
  void paint(Canvas canvas, Size size) {
    drawPitchBase(canvas, size);
    if (grid.length == cols * rows && cols > 0 && rows > 0) {
      final cw = size.width / cols;
      final ch = size.height / rows;
      final paint = Paint();
      for (var r = 0; r < rows; r++) {
        for (var c = 0; c < cols; c++) {
          final v = grid[r * cols + c];
          if (v < 0.02) continue;
          paint.color = heatColor(v);
          canvas.drawRect(
            Rect.fromLTWH(c * cw, r * ch, cw + 0.6, ch + 0.6),
            paint,
          );
        }
      }
    }
    drawPitchLines(canvas, size);
  }

  @override
  bool shouldRepaint(PitchHeatmapPainter oldDelegate) =>
      oldDelegate.grid != grid ||
      oldDelegate.cols != cols ||
      oldDelegate.rows != rows;
}

class PitchReplayPainter extends CustomPainter {
  final Offset? player; // normalized (x, y)
  final List<Offset> trail; // normalized trail points

  const PitchReplayPainter({this.player, this.trail = const []});

  @override
  void paint(Canvas canvas, Size size) {
    drawPitchBase(canvas, size);

    if (trail.length > 1) {
      final path = Path()
        ..moveTo(trail.first.dx * size.width, trail.first.dy * size.height);
      for (final p in trail.skip(1)) {
        path.lineTo(p.dx * size.width, p.dy * size.height);
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = HavColors.ink.withValues(alpha: 0.45)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }

    drawPitchLines(canvas, size);

    if (player != null) {
      final center = Offset(player!.dx * size.width, player!.dy * size.height);
      canvas.drawCircle(
          center, 9, Paint()..color = ui.Color.fromARGB(255, 255, 255, 255));
      canvas.drawCircle(center, 9, Paint()..color = HavColors.ink);
      canvas.drawCircle(
          center, 5.5, Paint()..color = const Color(0xFFFFFFFF));
      canvas.drawCircle(center, 3, Paint()..color = HavColors.heatHigh);
    }
  }

  @override
  bool shouldRepaint(PitchReplayPainter oldDelegate) =>
      oldDelegate.player != player || oldDelegate.trail != trail;
}
