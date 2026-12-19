/// Pitch formats supported by the Venue Library.
enum PitchFormat { elevenV11, miniSoccer, futsal }

extension PitchFormatX on PitchFormat {
  String get code => switch (this) {
        PitchFormat.elevenV11 => '11v11',
        PitchFormat.miniSoccer => 'mini_soccer',
        PitchFormat.futsal => 'futsal',
      };

  String get label => switch (this) {
        PitchFormat.elevenV11 => '11v11',
        PitchFormat.miniSoccer => 'Mini Soccer 7v7/8v8',
        PitchFormat.futsal => 'Futsal Outdoor',
      };

  double get lengthM => switch (this) {
        PitchFormat.elevenV11 => 105,
        PitchFormat.miniSoccer => 50,
        PitchFormat.futsal => 40,
      };

  double get widthM => switch (this) {
        PitchFormat.elevenV11 => 68,
        PitchFormat.miniSoccer => 30,
        PitchFormat.futsal => 20,
      };
}

PitchFormat pitchFormatFromCode(String? code) => switch (code) {
      '11v11' => PitchFormat.elevenV11,
      'mini_soccer' => PitchFormat.miniSoccer,
      'futsal' => PitchFormat.futsal,
      _ => PitchFormat.elevenV11,
    };

/// Speed zone classification (km/h) — spec section 3.3.
class SpeedZones {
  static const double walkingMax = 7.0;
  static const double joggingMax = 14.4;
  static const double runningMax = 19.8;
  static const double hsrMax = 25.2; // >= hsrMax is sprint

  static const List<String> keys = [
    'walking',
    'jogging',
    'running',
    'hsr',
    'sprint',
  ];

  static const List<String> labels = [
    'Walking',
    'Jogging',
    'Running',
    'HSR',
    'Sprint',
  ];

  static int zoneIndex(double speedKmh, {double sprintThresholdKmh = hsrMax}) {
    if (speedKmh >= sprintThresholdKmh) return 4;
    if (speedKmh < walkingMax) return 0;
    if (speedKmh < joggingMax) return 1;
    if (speedKmh < runningMax) return 2;
    return 3;
  }
}

/// Heart rate zones as fraction of max HR.
class HrZones {
  static const List<String> keys = ['z1', 'z2', 'z3', 'z4', 'z5'];
  static const List<String> labels = [
    'Z1 <60%',
    'Z2 60–70%',
    'Z3 70–80%',
    'Z4 80–90%',
    'Z5 90%+',
  ];

  static int zoneIndex(double bpm, double maxHr) {
    final pct = bpm / maxHr;
    if (pct < 0.6) return 0;
    if (pct < 0.7) return 1;
    if (pct < 0.8) return 2;
    if (pct < 0.9) return 3;
    return 4;
  }
}

class Defaults {
  static const double gpsOutlierSpeedMs = 11.5; // ~41.4 km/h
  static const double gpsOutlierJumpM = 15.0;
  static const double emaAlpha = 0.35;
  static const double sprintMinDurationSec = 1.5;
  static const double autoVenueRadiusM = 150.0;

  /// Google satellite (aerial) raster tiles for flutter_map. No API key needed;
  /// uses the public mt1 tile endpoint, so it requires network access.
  static const String satelliteTileUrl =
      'https://mt1.google.com/vt/lyrs=s&x={x}&y={y}&z={z}';
  static const double defaultSprintThresholdKmh = 25.2;
  static const double defaultMaxHr = 190.0;
  static const double kdeSigmaCells = 1.8;
  static const int kdeGridCols = 60;
  static const int kdeGridRows = 40;
}
