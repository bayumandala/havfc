import 'dart:isolate';
import 'dart:typed_data';

import '../../data/parsers/telemetry_parser.dart';
import '../../data/repository.dart';
import '../../domain/models/match_metrics.dart';
import '../../domain/models/track_point.dart';
import '../../domain/services/analytics_engine.dart';
import '../../domain/services/pitch_calibrator.dart';
import '../../domain/services/signal_processor.dart';
import '../../data/local/database.dart';

/// Result of parsing + cleaning + projecting + metrics, ready for the form.
class ProcessedImport {
  final String fileName;
  final Uint8List bytes;
  final DateTime startTime;
  final List<TrackPoint> points; // projected when venue matched
  final Venue? venue;
  final MatchMetrics metrics;
  final SplitConfig splits;
  final List<double> lapBoundaries;
  final double totalDurationSec;
  final String sourceFormat;

  const ProcessedImport({
    required this.fileName,
    required this.bytes,
    required this.startTime,
    required this.points,
    required this.venue,
    required this.metrics,
    required this.splits,
    required this.lapBoundaries,
    required this.totalDurationSec,
    required this.sourceFormat,
  });
}

class MatchPipeline {
  final HavfcRepository repo;

  MatchPipeline(this.repo);

  Future<ProcessedImport> process(
    Uint8List bytes,
    String fileName, {
    AnalyticsConfig config = defaultAnalyticsConfig,
  }) async {
    // Heavy parsing + cleaning on background isolates.
    final parsed = await Isolate.run(() => parseTelemetrySync(fileName, bytes));
    final cleaned = await Isolate.run(
      () => SignalProcessor.clean(parsed.samples),
    );

    final venues = await repo.allVenues();
    final c = PitchCalibrator.centroid(parsed.samples);
    final venue = PitchCalibrator.detectVenue(venues, c.lat, c.lon);

    var points = cleaned;
    if (venue != null) {
      final corners = VenueCorners.fromVenue(venue).corners;
      final h = PitchCalibrator.homographyFor(corners);
      if (h != null) points = PitchCalibrator.project(cleaned, h);
    }

    final totalDuration = cleaned.isEmpty
        ? 0.0
        : cleaned.last.t - cleaned.first.t;
    final splits = defaultSplitFor(totalDuration, parsed.lapBoundariesSec);
    final metrics = AnalyticsEngine.compute(points, splits, config: config);

    return ProcessedImport(
      fileName: fileName,
      bytes: bytes,
      startTime: parsed.startTime,
      points: points,
      venue: venue,
      metrics: metrics,
      splits: splits,
      lapBoundaries: parsed.lapBoundariesSec,
      totalDurationSec: totalDuration,
      sourceFormat: parsed.sourceFormat,
    );
  }

  Future<String> save(
    ProcessedImport p,
    MatchFormData form, {
    String userId = 'local',
    String? externalId,
  }) {
    return repo.saveImportedMatch(
      userId: userId,
      fileName: p.fileName,
      rawBytes: p.bytes,
      playedAt: p.startTime,
      points: p.points,
      venue: p.venue,
      metrics: p.metrics,
      splits: p.splits,
      form: form,
      externalId: externalId,
    );
  }
}
