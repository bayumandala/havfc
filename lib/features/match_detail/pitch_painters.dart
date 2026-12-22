import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../core/constants/palette.dart';
import '../../core/theme/pitch_heatmap_style.dart';
import '../../domain/services/pitch_display.dart';

const defaultPitchAspectRatio = 105 / 68;

enum PitchDisplayMode {
  heatmap('Heatmap'),
  positions('Titik posisi');

  const PitchDisplayMode(this.label);
  final String label;

  CustomPainter painter(PitchDisplayData data) => switch (this) {
    heatmap => PitchHeatmapPainter(
      grid: data.kde,
      cols: data.kdeCols,
      rows: data.kdeRows,
    ),
    positions => PitchPositionsPainter(points: data.insidePoints),
  };
}

class PitchModeSelector extends StatelessWidget {
  final PitchDisplayMode mode;
  final ValueChanged<PitchDisplayMode>? onChanged;

  const PitchModeSelector({
    super.key,
    required this.mode,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) => SegmentedButton<PitchDisplayMode>(
    style: SegmentedButton.styleFrom(
      minimumSize: const Size(0, kMinInteractiveDimension),
    ),
    showSelectedIcon: false,
    segments: [
      for (final option in PitchDisplayMode.values)
        ButtonSegment(value: option, label: Text(option.label)),
    ],
    selected: {mode},
    onSelectionChanged: onChanged == null
        ? null
        : (selection) => onChanged!(selection.single),
  );
}

class PitchPositionsPainter extends CustomPainter {
  final List<PitchDisplayPoint> points;

  const PitchPositionsPainter({required this.points});

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    final bounds = Offset.zero & size;
    canvas.clipRect(bounds);
    canvas.drawRect(
      bounds,
      Paint()..color = PitchHeatmapStyle.positionsBackground,
    );
    drawPitchLines(canvas, size, color: PitchHeatmapStyle.positionsLines);
    final marker = Paint()..color = HavColors.positiveInk;
    final radius = math.max(
      PitchHeatmapStyle.markerRadius,
      size.shortestSide * 0.011,
    );
    for (final point in points) {
      canvas.drawCircle(
        Offset(point.x! * size.width, point.y! * size.height),
        radius,
        marker,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(PitchPositionsPainter oldDelegate) =>
      oldDelegate.points != points;
}

void drawPitchBase(Canvas canvas, Size size) {
  canvas.drawRect(Offset.zero & size, Paint()..color = HavColors.sage);
}

/// Draws standard pitch markings for a 105 x 68 m pitch scaled to [size].
void drawPitchLines(
  Canvas canvas,
  Size size, {
  Color color = HavColors.pitchLine,
}) {
  final w = size.width, h = size.height;
  final strokeWidth = math.max(1.4, size.shortestSide * 0.0065);
  final inset = strokeWidth / 2;
  final line = Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = strokeWidth;

  canvas.drawRect(
    Rect.fromLTWH(inset, inset, w - strokeWidth, h - strokeWidth),
    line,
  );
  canvas.drawLine(Offset(w / 2, inset), Offset(w / 2, h - inset), line);
  canvas.drawCircle(Offset(w / 2, h / 2), 9.15 / 68 * h, line);

  // Penalty areas (16.5 m deep, 40.32 m wide).
  final paW = 16.5 / 105 * w;
  final paH = 40.32 / 68 * h;
  final paTop = (h - paH) / 2;
  canvas.drawRect(Rect.fromLTWH(inset, paTop, paW, paH), line);
  canvas.drawRect(Rect.fromLTWH(w - paW - inset, paTop, paW, paH), line);

  // Goal areas (5.5 m deep, 18.32 m wide).
  final gaW = 5.5 / 105 * w;
  final gaH = 18.32 / 68 * h;
  final gaTop = (h - gaH) / 2;
  canvas.drawRect(Rect.fromLTWH(inset, gaTop, gaW, gaH), line);
  canvas.drawRect(Rect.fromLTWH(w - gaW - inset, gaTop, gaW, gaH), line);

  // Penalty spots.
  final spot = Paint()..color = color;
  final spotRadius = math.max(2.0, strokeWidth * 1.4);
  canvas.drawCircle(Offset(11 / 105 * w, h / 2), spotRadius, spot);
  canvas.drawCircle(Offset(w - 11 / 105 * w, h / 2), spotRadius, spot);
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
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    drawPitchBase(canvas, size);
    if (grid.length == cols * rows && cols > 0 && rows > 0) {
      final recorder = ui.PictureRecorder();
      final gridCanvas = Canvas(recorder);
      final paint = Paint()..isAntiAlias = false;
      const colors = PitchHeatmapStyle.colors;
      const stops = PitchHeatmapStyle.stops;
      for (var r = 0; r < rows; r++) {
        for (var c = 0; c < cols; c++) {
          // Lift secondary activity while keeping the peak at full intensity.
          final density = math.sqrt(grid[r * cols + c].clamp(0.0, 1.0));
          final upper = stops.indexWhere((stop) => stop >= density, 1);
          paint.color = Color.lerp(
            colors[upper - 1],
            colors[upper],
            (density - stops[upper - 1]) / (stops[upper] - stops[upper - 1]),
          )!;
          gridCanvas.drawRect(
            Rect.fromLTWH(c.toDouble(), r.toDouble(), 1, 1),
            paint,
          );
        }
      }
      final picture = recorder.endRecording();
      final image = picture.toImageSync(cols, rows);
      picture.dispose();
      canvas.drawImageRect(
        image,
        Rect.fromLTWH(0, 0, cols.toDouble(), rows.toDouble()),
        Offset.zero & size,
        Paint()..filterQuality = FilterQuality.low,
      );
      image.dispose();
    }
    drawPitchLines(canvas, size);
    canvas.restore();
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

  final bool isEstimated;

  const PitchReplayPainter({
    this.player,
    this.trail = const [],
    this.isEstimated = false,
  });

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
      canvas.drawCircle(center, 9, Paint()..color = HavColors.ink);
      canvas.drawCircle(center, 5.5, Paint()..color = HavColors.surface);
      if (!isEstimated) {
        canvas.drawCircle(center, 3, Paint()..color = HavColors.heatHigh);
      }
    }
  }

  @override
  bool shouldRepaint(PitchReplayPainter oldDelegate) =>
      oldDelegate.player != player ||
      oldDelegate.trail != trail ||
      oldDelegate.isEstimated != isEstimated;
}
