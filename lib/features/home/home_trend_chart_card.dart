import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/palette.dart';
import '../../core/theme/widgets.dart';
import '../../core/utils/format.dart';
import '../../data/local/database.dart';

class HomeTrendChartCard extends StatelessWidget {
  final List<Match> trend;

  const HomeTrendChartCard({super.key, required this.trend});

  @override
  Widget build(BuildContext context) {
    if (trend.length < 2) {
      return HavCard(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 26),
        child: Column(
          children: [
            Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: HavColors.sage.withValues(alpha: 0.18),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.show_chart_rounded,
                size: 22,
                color: HavColors.ink,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Belum cukup data tren',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 4),
            Text(
              'Import minimal 2 pertandingan untuk membandingkan intensitas work rate.',
              style: Theme.of(context).textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    final values = [for (final m in trend) m.workRateMpm];
    final minVal = values.reduce(math.min);
    final maxVal = values.reduce(math.max);
    final avgVal = values.reduce((a, b) => a + b) / values.length;
    final delta = values.last - values[values.length - 2];

    // Add comfortable breathing room so real match variance (75–125 m/min) is legible.
    var minY = ((minVal - 12) / 10).floor() * 10.0;
    if (minY < 0) minY = 0;
    var maxY = ((maxVal + 12) / 10).ceil() * 10.0;
    if (maxY - minY < 20) maxY = minY + 20;
    final yInterval = ((maxY - minY) / 3 / 10).ceil() * 10.0;

    final isPositive = delta >= 0;
    final deltaColor = isPositive ? HavColors.positiveInk : HavColors.heatPeak;
    final deltaBg = isPositive
        ? HavColors.sage.withValues(alpha: 0.20)
        : HavColors.heatPeak.withValues(alpha: 0.12);
    final deltaText = '${isPositive ? '+' : ''}${delta.toStringAsFixed(1)}';

    final step = trend.length <= 4 ? 1 : (trend.length - 1) / 3;
    final visibleTicks = <int>{0, trend.length - 1};
    for (var i = 1; i < trend.length - 1; i++) {
      if (step == 1 || (i % step.round() == 0 && trend.length - 1 - i >= 1)) {
        visibleTicks.add(i);
      }
    }

    return RepaintBoundary(
      child: HavCard(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Rata-rata ${trend.length} laga terakhir',
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                      const SizedBox(height: 2),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text(
                              avgVal.toStringAsFixed(1),
                              style: const TextStyle(
                                fontFamily: 'Plus Jakarta Sans',
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                                color: HavColors.ink,
                                letterSpacing: -0.3,
                                fontFeatures: [ui.FontFeature.tabularFigures()],
                              ),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'm/min',
                              style: Theme.of(context).textTheme.labelSmall,
                            ),
                            const SizedBox(width: 10),
                            Text(
                              'Puncak ${maxVal.toStringAsFixed(1)}',
                              style: Theme.of(context).textTheme.labelSmall
                                  ?.copyWith(
                                    fontFeatures: const [
                                      ui.FontFeature.tabularFigures(),
                                    ],
                                  ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: deltaBg,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isPositive
                            ? Icons.arrow_upward_rounded
                            : Icons.arrow_downward_rounded,
                        size: 12,
                        color: deltaColor,
                      ),
                      const SizedBox(width: 2),
                      Text(
                        deltaText,
                        style: TextStyle(
                          fontFamily: 'Plus Jakarta Sans',
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: deltaColor,
                          fontFeatures: const [ui.FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 176,
              child: Padding(
                padding: const EdgeInsets.only(right: 10, top: 6),
                child: LineChart(
                  duration: const Duration(milliseconds: 900),
                  curve: Curves.easeOutCubic,
                  LineChartData(
                    minY: minY,
                    maxY: maxY,
                    extraLinesData: ExtraLinesData(
                      horizontalLines: [
                        HorizontalLine(
                          y: avgVal,
                          color: HavColors.inkSecondary.withValues(alpha: 0.4),
                          strokeWidth: 1,
                          dashArray: [4, 4],
                        ),
                      ],
                    ),
                    gridData: FlGridData(
                      show: true,
                      drawVerticalLine: false,
                      horizontalInterval: yInterval,
                      getDrawingHorizontalLine: (_) =>
                          const FlLine(color: HavColors.border, strokeWidth: 1),
                    ),
                    borderData: FlBorderData(show: false),
                    lineTouchData: LineTouchData(
                      touchTooltipData: LineTouchTooltipData(
                        fitInsideHorizontally: true,
                        fitInsideVertically: true,
                        tooltipPadding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        tooltipBorderRadius: BorderRadius.circular(10),
                        getTooltipColor: (_) => HavColors.ink,
                        getTooltipItems: (touchedSpots) {
                          return touchedSpots.map((spot) {
                            final i = spot.x.toInt();
                            if (i < 0 || i >= trend.length) return null;
                            final m = trend[i];
                            return LineTooltipItem(
                              '${fmtShortDate(m.playedAt)}\n${fmtMpm(m.workRateMpm)}',
                              const TextStyle(
                                fontFamily: 'Inter',
                                color: HavColors.background,
                                fontWeight: FontWeight.w600,
                                fontSize: 11,
                                height: 1.3,
                                fontFeatures: [ui.FontFeature.tabularFigures()],
                              ),
                            );
                          }).toList();
                        },
                      ),
                    ),
                    titlesData: FlTitlesData(
                      topTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      rightTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 34,
                          interval: yInterval,
                          getTitlesWidget: (value, meta) {
                            if (value == meta.min || value == meta.max) {
                              return const SizedBox.shrink();
                            }
                            return Text(
                              value.toStringAsFixed(0),
                              style: Theme.of(context).textTheme.labelSmall
                                  ?.copyWith(
                                    fontFeatures: const [
                                      ui.FontFeature.tabularFigures(),
                                    ],
                                  ),
                            );
                          },
                        ),
                      ),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 26,
                          interval: 1,
                          getTitlesWidget: (value, meta) {
                            final i = value.toInt();
                            if (i < 0 ||
                                i >= trend.length ||
                                !visibleTicks.contains(i)) {
                              return const SizedBox.shrink();
                            }
                            return Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(
                                fmtShortDate(trend[i].playedAt),
                                style: Theme.of(context).textTheme.labelSmall,
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    lineBarsData: [
                      LineChartBarData(
                        spots: [
                          for (var i = 0; i < trend.length; i++)
                            FlSpot(i.toDouble(), trend[i].workRateMpm),
                        ],
                        isCurved: true,
                        curveSmoothness: 0.28,
                        preventCurveOverShooting: true,
                        gradient: const LinearGradient(
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                          colors: [HavColors.sage, HavColors.positiveInk],
                        ),
                        barWidth: 3,
                        shadow: Shadow(
                          color: HavColors.sage.withValues(alpha: 0.35),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                        isStrokeCapRound: true,
                        dotData: FlDotData(
                          show: true,
                          getDotPainter: (spot, _, _, index) {
                            final isLatest = index == trend.length - 1;
                            return FlDotCirclePainter(
                              radius: isLatest ? 6 : 3.2,
                              color: isLatest
                                  ? HavColors.ink
                                  : HavColors.surface,
                              strokeWidth: isLatest ? 3 : 2,
                              strokeColor: isLatest
                                  ? HavColors.sage
                                  : HavColors.positiveInk,
                            );
                          },
                        ),
                        belowBarData: BarAreaData(
                          show: true,
                          gradient: LinearGradient(
                            colors: [
                              HavColors.sage.withValues(alpha: 0.28),
                              HavColors.sage.withValues(alpha: 0.0),
                            ],
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
