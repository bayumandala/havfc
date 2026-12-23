import 'dart:convert';
import 'dart:typed_data';

import 'package:fit_tool/fit_tool.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:havfc/data/parsers/fit_parser.dart';
import 'package:havfc/data/parsers/gpx_parser.dart';
import 'package:havfc/data/parsers/telemetry_parser.dart';

void main() {
  test('GPX parses trackpoints, time and hr extension', () {
    const xml = '''
<?xml version="1.0" encoding="UTF-8"?>
<gpx version="1.1" creator="test" xmlns="http://www.topografix.com/GPX/1/1"
     xmlns:gpxtpx="http://www.garmin.com/xmlschemas/TrackPointExtension/v1">
  <trk><trkseg>
    <trkpt lat="-6.2000" lon="106.8000">
      <ele>10</ele>
      <time>2026-01-10T08:00:00Z</time>
      <extensions><gpxtpx:TrackPointExtension><gpxtpx:hr>140</gpxtpx:hr></gpxtpx:TrackPointExtension></extensions>
    </trkpt>
    <trkpt lat="-6.2001" lon="106.8001">
      <time>2026-01-10T08:00:01Z</time>
      <extensions><gpxtpx:TrackPointExtension><gpxtpx:hr>142</gpxtpx:hr></gpxtpx:TrackPointExtension></extensions>
    </trkpt>
  </trkseg></trk>
</gpx>''';
    final parsed = parseGpxString(xml);
    expect(parsed.sourceFormat, 'gpx');
    expect(parsed.samples.length, 2);
    expect(parsed.samples[0].hr, 140);
    expect(parsed.samples[1].t, closeTo(1.0, 1e-9));
    expect(parsed.startTime, DateTime.utc(2026, 1, 10, 8));
  });

  test('GPX without trkpt throws FormatException', () {
    expect(() => parseGpxString('<gpx></gpx>'), throwsFormatException);
  });

  test('invalid XML throws FormatException', () {
    expect(() => parseGpxString('<gpx><trk>'), throwsFormatException);
  });

  test('FIT synthetic file roundtrip with records + laps', () {
    final builder = FitFileBuilder();
    final start = DateTime.utc(2026, 1, 10, 8);
    int tsMs(int sec) =>
        start.add(Duration(seconds: sec)).millisecondsSinceEpoch;

    for (var i = 0; i < 10; i++) {
      final m = RecordMessage();
      m.timestamp = tsMs(i);
      m.positionLat = -6.2 + i * 0.00002;
      m.positionLong = 106.8 + i * 0.00002;
      m.speed = 2.5;
      m.heartRate = 135 + i;
      m.cadence = 80;
      m.distance = i * 2.5;
      builder.add(m);
    }

    final lap1 = LapMessage();
    lap1.startTime = tsMs(0);
    lap1.timestamp = tsMs(4);
    builder.add(lap1);
    final lap2 = LapMessage();
    lap2.startTime = tsMs(4);
    lap2.timestamp = tsMs(9);
    builder.add(lap2);

    final bytes = Uint8List.fromList(builder.build().toBytes(checkCrc: false));
    final parsed = parseFitBytes(bytes);

    expect(parsed.sourceFormat, 'fit');
    expect(parsed.samples.length, 10);
    expect(parsed.samples.first.lat, closeTo(-6.2, 1e-5));
    expect(parsed.samples.last.lon, closeTo(106.8 + 9 * 0.00002, 1e-5));
    expect(parsed.samples[3].hr, 138);
    expect(parsed.samples[3].t, closeTo(3.0, 1e-9));
    expect(parsed.startTime, start);
    // lap2 starts at t=4 -> boundary candidate
    expect(parsed.lapBoundariesSec.any((t) => (t - 4.0).abs() < 1e-9), isTrue);
  });

  test('telemetry dispatcher decodes UTF-8 GPX with BOM', () {
    const xml =
        '\uFEFF<?xml version="1.0" encoding="UTF-8"?>'
        '<gpx><trk><name>Lapangan café</name><trkseg>'
        '<trkpt lat="-6.2" lon="106.8"><time>2026-01-10T08:00:00Z</time></trkpt>'
        '</trkseg></trk></gpx>';
    final parsed = parseTelemetrySync(
      'utf8.gpx',
      Uint8List.fromList(utf8.encode(xml)),
    );
    expect(parsed.sourceFormat, 'gpx');
    expect(parsed.samples.length, 1);
  });

  test('telemetry dispatcher rejects unsupported extension', () {
    expect(
      () => parseTelemetrySync('file.csv', Uint8List(0)),
      throwsFormatException,
    );
  });
}
