import '../constants/palette.dart';

abstract final class PitchHeatmapStyle {
  static const colors = [
    HavColors.heatLow,
    HavColors.heatMid,
    HavColors.heatHigh,
    HavColors.heatPeak,
  ];

  static const markerRadius = 3.0;
  static const estimateRadius = 1.8;

  static const stops = [0.0, 0.30, 0.68, 1.0];
}
