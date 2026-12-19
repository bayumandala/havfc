import 'package:xml/xml.dart';

import '../../domain/models/track_point.dart';

/// Parses a .GPX track (trkpt + optional hr extension) into raw samples.
ParsedTelemetry parseGpxString(String xmlString) {
  final XmlDocument doc;
  try {
    doc = XmlDocument.parse(xmlString);
  } catch (e) {
    throw FormatException('GPX tidak dapat dibaca: $e');
  }

  final samples = <RawSample>[];
  DateTime? startTime;
  double? prevT;

  for (final el in doc.descendants.whereType<XmlElement>()) {
    if (el.localName != 'trkpt') continue;
    final lat = double.tryParse(el.getAttribute('lat') ?? '');
    final lon = double.tryParse(el.getAttribute('lon') ?? '');
    if (lat == null || lon == null) continue;

    DateTime? time;
    double? hr;
    for (final child in el.descendants.whereType<XmlElement>()) {
      if (child.localName == 'time' && time == null) {
        time = DateTime.tryParse(child.innerText.trim())?.toUtc();
      } else if (child.localName == 'hr' && hr == null) {
        hr = double.tryParse(child.innerText.trim());
      }
    }

    double t;
    if (time != null) {
      startTime ??= time;
      t = time.difference(startTime).inMilliseconds / 1000.0;
    } else {
      startTime ??= DateTime.now().toUtc();
      // Fall back to 1 Hz spacing when timestamps are missing.
      t = prevT == null ? 0 : prevT + 1;
    }
    prevT = t;
    samples.add(RawSample(
      t: t,
      lat: lat,
      lon: lon,
      hr: hr,
      speedMs: null,
    ));
  }

  if (samples.isEmpty || startTime == null) {
    throw const FormatException('File GPX tidak berisi trkpt GPS.');
  }

  return ParsedTelemetry(
    startTime: startTime,
    samples: samples,
    sourceFormat: 'gpx',
  );
}
