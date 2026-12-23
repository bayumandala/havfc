import 'dart:typed_data';

import 'package:fit_tool/fit_tool.dart';

import '../../domain/models/track_point.dart';

/// Parses a Garmin .FIT activity file into raw 1 Hz samples.
/// Throws [FormatException] when no usable GPS records are found.
///
/// Note: fit_tool surfaces FIT `date_time` fields as milliseconds since the
/// Unix epoch (UTC), already adjusted from the FIT epoch (1989-12-31).
ParsedTelemetry parseFitBytes(Uint8List bytes) {
  final FitFile file;
  try {
    file = FitFile.fromBytes(bytes, checkCrc: false);
  } catch (e) {
    throw FormatException('FIT file tidak dapat dibaca: $e');
  }

  final samples = <RawSample>[];
  final lapStartsMs = <int>[];
  int? firstTsMs;

  for (final record in file.records) {
    final message = record.message;
    if (message is RecordMessage) {
      final tsMs = message.timestamp;
      final lat = message.positionLat;
      final lon = message.positionLong;
      if (tsMs == null || lat == null || lon == null) continue;
      if (lat == 0 && lon == 0) continue; // no GPS fix yet
      firstTsMs ??= tsMs;
      samples.add(
        RawSample(
          t: (tsMs - firstTsMs) / 1000.0,
          lat: lat,
          lon: lon,
          speedMs: message.enhancedSpeed ?? message.speed,
          hr: message.heartRate?.toDouble(),
          cadence: message.cadence?.toDouble(),
          distanceM: message.distance,
        ),
      );
    } else if (message is LapMessage) {
      final start = message.startTime;
      if (start != null) lapStartsMs.add(start);
    }
  }

  if (samples.isEmpty || firstTsMs == null) {
    throw const FormatException('File FIT tidak berisi rekaman GPS.');
  }

  lapStartsMs.sort();
  // Every lap start after the first marks a Lap-button press boundary.
  final boundaries = lapStartsMs
      .skip(1)
      .map((s) => (s - firstTsMs!) / 1000.0)
      .where((t) => t > 0 && t < samples.last.t)
      .toList();

  return ParsedTelemetry(
    startTime: DateTime.fromMillisecondsSinceEpoch(firstTsMs, isUtc: true),
    samples: samples,
    lapBoundariesSec: boundaries,
    sourceFormat: 'fit',
  );
}
