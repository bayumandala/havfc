import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:havfc/domain/services/pitch_calibrator.dart';
import 'package:havfc/domain/services/pitch_display.dart';
import 'package:havfc/domain/services/track_interpolation.dart';
import 'package:havfc/features/match_detail/match_recap_export_screen.dart';
import 'package:havfc/features/match_detail/pitch_painters.dart';

void main() {
  test('pitchFieldRect centers pitch symmetrically inside card', () {
    const cardLeft = 64.0;
    const cardRight = 468.0;
    const cardCenterX = (cardLeft + cardRight) / 2;

    for (final ratio in [105 / 68, 1.2, 2.0]) {
      final field = MatchRecapPainter.pitchFieldRect(ratio);
      expect(field.center.dx, closeTo(cardCenterX, 0.01));
      expect(field.left, greaterThanOrEqualTo(92.0 - 0.01));
      expect(field.right, lessThanOrEqualTo(440.0 + 0.01));
      expect(field.top, greaterThanOrEqualTo(1236.0 - 0.01));
      expect(field.bottom, lessThanOrEqualTo(1712.0 + 0.01));
      expect(field.height / field.width, closeTo(ratio, 0.01));
    }
  });

  testWidgets('MatchRecapPainter renders 1080x1920 cleanly across modes', (
    tester,
  ) async {
    final homography = PitchCalibrator.homographyFor(const [
      [0.0, 0.0],
      [0.0, 0.001],
      [0.001, 0.001],
      [0.001, 0.0],
    ])!;
    final pitch = buildPitchDisplay(const [
      DisplayTrackPoint(t: 0, lat: 0.0004, lon: 0.0005, isEstimated: false),
      DisplayTrackPoint(t: 1, lat: 0.0006, lon: 0.0007, isEstimated: false),
    ], homography);

    for (final mode in PitchDisplayMode.values) {
      for (final data in [pitch, null]) {
        final painter = MatchRecapPainter(
          title: 'MATCH\nRECAP',
          startDateLabel: '22-Dec 16:00',
          vignette: true,
          photo: null,
          durationMinutes: 90,
          distanceKm: 102.4,
          topSpeed: 31.8,
          avgHr: 164,
          sprints: 28,
          pitch: data,
          pitchMode: mode,
          pitchAspectRatio: defaultPitchAspectRatio,
        );

        final recorder = ui.PictureRecorder();
        painter.paint(ui.Canvas(recorder), const ui.Size(1080, 1920));
        final picture = recorder.endRecording();
        final image = await picture.toImage(1080, 1920);
        expect(image.width, 1080);
        expect(image.height, 1920);
        image.dispose();
        picture.dispose();
      }
    }
  });
}
