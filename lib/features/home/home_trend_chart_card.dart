import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/palette.dart';
import '../../core/theme/widgets.dart';
import '../../core/utils/format.dart';
import '../../data/local/database.dart';

enum _Metric {
  rate('Work Rate', 'm/min'),
  distance('Jarak', 'km'),
  sprint('Sprint', '×'),
  speed('Top Speed', 'km/h'),
  pulse('HR', 'bpm');

  const _Metric(this.label, this.unit);
  final String label, unit;
  double value(Match m) => switch (this) {
    rate => m.workRateMpm,
    distance => m.totalDistanceM / 1000,
    sprint => m.sprintCount.toDouble(),
    speed => m.topSpeedKmh,
    pulse => m.avgHr!.toDouble(),
  };
}

class HomeTrendChartCard extends StatefulWidget {
  final List<Match> trend;

  const HomeTrendChartCard({super.key, required this.trend});

  @override
  State<HomeTrendChartCard> createState() => _TrendState();
}

class _TrendState extends State<HomeTrendChartCard> {
  _Metric metric = _Metric.rate;
  @override
  Widget build(BuildContext context) {
    final trend = widget.trend
        .where((m) => metric != _Metric.pulse || m.avgHr != null)
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final option in _Metric.values)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    showCheckmark: false,
                    label: Text(option.label),
                    selected: metric == option,
                    selectedColor: HavColors.sage.withValues(alpha: 0.22),
                    onSelected: (_) => setState(() => metric = option),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        _chart(context, trend),
      ],
    );
  }

  Widget _chart(BuildContext context, List<Match> trend) {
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
              'Perlu dua laga dengan data metrik ini dalam delapan laga terakhir.',
              style: Theme.of(context).textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    final values = [for (final m in trend) metric.value(m)];
    final minVal = values.reduce(math.min);
    final maxVal = values.reduce(math.max);
    final avgVal = values.reduce((a, b) => a + b) / values.length;
    final delta = values.last - values[values.length - 2];

    final padding = math.max(0.5, (maxVal - minVal) * 0.18);
    final minY = math.max(0.0, minVal - padding);
    final maxY = maxVal + padding;
    final yInterval = (maxY - minY) / 3;

    final isPositive = delta >= 0;
    final deltaColor = Theme.of(context).colorScheme.onSurface;
    final deltaBg = metric == _Metric.pulse || delta == 0
        ? HavColors.inkSecondary.withValues(alpha: 0.12)
        : isPositive
        ? HavColors.sage.withValues(alpha: 0.20)
        : HavColors.inkSecondary.withValues(alpha: 0.12);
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
                        'Rerata ${trend.length} laga dengan data',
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
                                letterSpacing: -0.3,
                                fontFeatures: [ui.FontFeature.tabularFigures()],
                              ),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              metric.unit,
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
                        delta == 0
                            ? Icons.horizontal_rule
                            : isPositive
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
            Text(
              'Selisih dua laga terakhir dengan data (${metric.unit})',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 176,
              child: Padding(
                padding: const EdgeInsets.only(right: 10, top: 6),
                child: LineChart(
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 500),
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
                              '${fmtShortDate(m.playedAt)}\n${m.title}\n${metric.value(m).toStringAsFixed(1)} ${metric.unit}',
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
                              value.toStringAsFixed(yInterval < 1 ? 1 : 0),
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
                            FlSpot(i.toDouble(), values[i]),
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
