import 'dart:typed_data';

import '../../domain/models/track_point.dart';
import 'fit_parser.dart';
import 'gpx_parser.dart';

/// Dispatches by file extension. Pure Dart — safe inside an isolate.
ParsedTelemetry parseTelemetrySync(String fileName, Uint8List bytes) {
  final lower = fileName.toLowerCase();
  if (lower.endsWith('.fit')) return parseFitBytes(bytes);
  if (lower.endsWith('.gpx')) {
    return parseGpxString(String.fromCharCodes(bytes));
  }
  throw const FormatException('Format tidak didukung. Gunakan .FIT atau .GPX.');
}
