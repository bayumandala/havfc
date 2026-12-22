import 'dart:ui';

import '../constants/palette.dart';

abstract final class PitchHeatmapStyle {
  static const colors = [
    HavColors.heatLow,
    HavColors.heatMid,
    HavColors.heatHigh,
    HavColors.heatPeak,
  ];

  static final positionsBackground = Color.lerp(
    HavColors.surface,
    HavColors.sage,
    0.22,
  )!;
  static final positionsLines = HavColors.positiveInk.withValues(alpha: 0.68);
  static const markerRadius = 1.8;

  static const stops = [0.0, 0.30, 0.68, 1.0];
}
