import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/palette.dart';
import '../../core/theme/widgets.dart';
import '../../core/utils/format.dart';
import '../../data/local/database.dart';

const _highIntensityMpm = 100.0;

// Resolved scopes are ordered month/year/all so [index] maps to tab position.
enum HomeSummaryScope { month, year, all, auto }

class HomeSummaryStats {
  final int count;
  final double totalDistanceM;
  final double avgWorkRateMpm;
  final int totalSprints;
  final double peakSpeedKmh;
  final int totalDurationSec;
  final int totalGoals;
  final int totalAssists;
  final double? avgRating;

  const HomeSummaryStats({
    required this.count,
    required this.totalDistanceM,
    required this.avgWorkRateMpm,
    required this.totalSprints,
    required this.peakSpeedKmh,
    required this.totalDurationSec,
    required this.totalGoals,
    required this.totalAssists,
    required this.avgRating,
  });

  factory HomeSummaryStats.fromMatches(List<Match> matches) {
    if (matches.isEmpty) {
      return const HomeSummaryStats(
        count: 0,
        totalDistanceM: 0,
        avgWorkRateMpm: 0,
        totalSprints: 0,
        peakSpeedKmh: 0,
        totalDurationSec: 0,
        totalGoals: 0,
        totalAssists: 0,
        avgRating: null,
      );
    }

    var distance = 0.0;
    var workRate = 0.0;
    var sprints = 0;
    var peakSpeed = 0.0;
    var duration = 0;
    var goals = 0;
    var assists = 0;
    var ratingSum = 0.0;
    var ratingCount = 0;

    for (final m in matches) {
      distance += m.totalDistanceM;
      workRate += m.workRateMpm;
      sprints += m.sprintCount;
      if (m.topSpeedKmh > peakSpeed) peakSpeed = m.topSpeedKmh;
      duration += m.durationSec;
      goals += m.goals;
      assists += m.assists;
      if (m.rating != null) {
        ratingSum += m.rating!;
        ratingCount++;
      }
    }

    return HomeSummaryStats(
      count: matches.length,
      totalDistanceM: distance,
      avgWorkRateMpm: workRate / matches.length,
      totalSprints: sprints,
      peakSpeedKmh: peakSpeed,
      totalDurationSec: duration,
      totalGoals: goals,
      totalAssists: assists,
      avgRating: ratingCount == 0 ? null : ratingSum / ratingCount,
    );
  }

  double get avgDistanceM => count == 0 ? 0 : totalDistanceM / count;
}

/// Header for the summary bento: underline tabs, then the active period
/// label swinging up from its bottom hinge above a divider line.
class HomeSummaryHeader extends StatelessWidget {
  final HomeSummaryScope scope;
  final String periodLabel;
  final int scopedCount;
  final ValueChanged<HomeSummaryScope> onChanged;

  const HomeSummaryHeader({
    super.key,
    required this.scope,
    required this.periodLabel,
    required this.scopedCount,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final countLabel = scopedCount == 1 ? '1 laga' : '$scopedCount laga';

    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _ScopeTabs(scope: scope, onChanged: onChanged),
          const SizedBox(height: 14),
          Container(
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: HavColors.border)),
            ),
            padding: const EdgeInsets.only(bottom: 9),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(child: _HingePeriodLabel(text: periodLabel)),
                const SizedBox(width: 12),
                Padding(
                  padding: const EdgeInsets.only(bottom: 2),
                  child: Text(
                    countLabel,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontFeatures: const [ui.FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Period label that hinges up letter by letter from its bottom edge,
/// like a flap swinging open from the divider line underneath it.
class _HingePeriodLabel extends StatefulWidget {
  final String text;

  const _HingePeriodLabel({required this.text});

  @override
  State<_HingePeriodLabel> createState() => _HingePeriodLabelState();
}

class _HingePeriodLabelState extends State<_HingePeriodLabel>
    with SingleTickerProviderStateMixin {
  static const _charMs = 380;
  static const _staggerMs = 30;

  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: _durationFor());
    _restart();
  }

  @override
  void didUpdateWidget(_HingePeriodLabel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text) _restart();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Duration _durationFor() =>
      Duration(milliseconds: _charMs + (widget.text.length - 1) * _staggerMs);

  void _restart() {
    _controller.duration = _durationFor();
    _controller.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final style = TextStyle(
      fontFamily: 'Plus Jakarta Sans',
      fontSize: 19,
      fontWeight: FontWeight.w700,
      color: Theme.of(context).colorScheme.onSurface,
      letterSpacing: -0.4,
      height: 1.1,
    );

    if (reduceMotion || MediaQuery.textScalerOf(context).scale(19) > 21) {
      return Text(widget.text, style: style);
    }
    return Semantics(
      container: true,
      label: widget.text,
      child: ExcludeSemantics(
        child: SizedBox(
          height: 24,
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              final totalMs = _controller.duration!.inMilliseconds.toDouble();
              final elapsed = _controller.value * totalMs;
              return Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (var i = 0; i < widget.text.length; i++)
                    _hingeChar(
                      widget.text[i],
                      i,
                      elapsed,
                      totalMs,
                      reduceMotion,
                      style,
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _hingeChar(
    String char,
    int index,
    double elapsed,
    double totalMs,
    bool reduceMotion,
    TextStyle style,
  ) {
    final local = reduceMotion
        ? 1.0
        : ((elapsed - index * _staggerMs) / _charMs).clamp(0.0, 1.0);
    final eased = Curves.easeOutBack.transform(local);
    final matrix = Matrix4.identity()
      ..setEntry(3, 2, 0.0018)
      ..rotateX((1 - eased) * -1.25);
    return Transform(
      alignment: Alignment.bottomCenter,
      transform: matrix,
      child: Opacity(
        opacity: (local * 2.2).clamp(0.0, 1.0),
        child: Text(char, style: style, maxLines: 1),
      ),
    );
  }
}

/// Keep all three periods reachable with large system text.
class _ScopeTabs extends StatelessWidget {
  final HomeSummaryScope scope;
  final ValueChanged<HomeSummaryScope> onChanged;

  const _ScopeTabs({required this.scope, required this.onChanged});

  static const _tabs = [
    (HomeSummaryScope.month, 'Bulan ini'),
    (HomeSummaryScope.year, 'Tahun ini'),
    (HomeSummaryScope.all, 'Semua'),
  ];

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: 'Periode ringkasan',
      child: SizedBox(
        height: MediaQuery.textScalerOf(context).scale(14) > 20 ? 72 : 48,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final segmentWidth = constraints.maxWidth / _tabs.length;
            return Material(
              color: Colors.transparent,
              child: Stack(
                children: [
                  Row(
                    children: [
                      for (final (tabScope, label) in _tabs)
                        Expanded(
                          child: _ScopeTab(
                            label: label,
                            selected: tabScope == scope,
                            onTap: () => _select(tabScope),
                          ),
                        ),
                    ],
                  ),
                  AnimatedPositioned(
                    left: scope.index * segmentWidth + 16,
                    bottom: 0,
                    width: segmentWidth - 32,
                    height: 3,
                    duration: const Duration(milliseconds: 240),
                    curve: Curves.easeOutCubic,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: HavColors.sage,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  void _select(HomeSummaryScope tabScope) {
    if (tabScope == scope) return;
    HapticFeedback.selectionClick();
    onChanged(tabScope);
  }
}

class _ScopeTab extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _ScopeTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        splashColor: HavColors.ink.withValues(alpha: 0.06),
        highlightColor: Colors.transparent,
        child: Center(
          child: AnimatedDefaultTextStyle(
            duration: const Duration(milliseconds: 160),
            curve: Curves.easeOutCubic,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 14,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected
                  ? Theme.of(context).colorScheme.onSurface
                  : Theme.of(context).colorScheme.onSurfaceVariant,
              height: 1,
            ),
            child: Text(label),
          ),
        ),
      ),
    );
  }
}

class HomeSummaryBento extends StatelessWidget {
  final HomeSummaryStats stats;
  final String emptyLabel;

  const HomeSummaryBento({
    super.key,
    required this.stats,
    required this.emptyLabel,
  });

  @override
  Widget build(BuildContext context) {
    final intensityRatio = (stats.avgWorkRateMpm / 115.0).clamp(0.0, 1.0);
    final intensityLabel = stats.count == 0
        ? emptyLabel
        : stats.avgWorkRateMpm >= _highIntensityMpm
        ? 'Intensitas tinggi'
        : stats.avgWorkRateMpm >= 80
        ? 'Tempo aktif'
        : 'Tempo ringan';

    return Column(
      children: [
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: HavCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Total Jarak',
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          HavIconBadge(
                            icon: Icons.directions_run_rounded,
                            size: 30,
                            iconSize: 16,
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      HavUnitNumber(
                        value: (stats.totalDistanceM / 1000).toStringAsFixed(2),
                        unit: 'km',
                        animate: true,
                      ),
                      const Spacer(),
                      const SizedBox(height: 8),
                      Text(
                        stats.count == 0
                            ? '0 laga tercatat'
                            : 'Rata-rata ${fmtKm(stats.avgDistanceM)} / laga',
                        style: Theme.of(context).textTheme.bodySmall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: HavCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Work Rate',
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          HavIconBadge(
                            icon: Icons.speed_rounded,
                            size: 30,
                            iconSize: 16,
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      HavUnitNumber(
                        value: stats.avgWorkRateMpm.toStringAsFixed(1),
                        unit: 'm/min',
                        animate: true,
                      ),
                      const Spacer(),
                      const SizedBox(height: 8),
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          HavAnimatedBar(
                            value: intensityRatio,
                            color: stats.avgWorkRateMpm >= _highIntensityMpm
                                ? HavColors.positiveInk
                                : HavColors.sage,
                            height: 6,
                          ),
                          // Threshold tick at 100 m/min of the 115 gauge.
                          // Alignment avoids LayoutBuilder (illegal inside
                          // the surrounding IntrinsicHeight).
                          Align(
                            alignment: Alignment(
                              -1 + 2 * (_highIntensityMpm / 115.0),
                              0,
                            ),
                            child: Container(
                              width: 1.5,
                              height: 10,
                              decoration: BoxDecoration(
                                color: HavColors.ink.withValues(alpha: 0.55),
                                borderRadius: BorderRadius.circular(999),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Text(
                        intensityLabel,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: Theme.of(context).brightness == Brightness.dark
                              ? HavColors.background
                              : stats.avgWorkRateMpm >= _highIntensityMpm
                              ? HavColors.positiveInk
                              : HavColors.inkSecondary,
                          fontWeight: stats.avgWorkRateMpm >= _highIntensityMpm
                              ? FontWeight.w600
                              : FontWeight.w500,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        HavStripCard(
          metrics: [
            HavStripMetric(
              icon: Icons.bolt_rounded,
              label: 'Sprint',
              value: '${stats.totalSprints}x',
            ),
            HavStripMetric(
              icon: Icons.trending_up_rounded,
              label: 'Top Speed',
              value: fmtSpeedKmh(stats.peakSpeedKmh),
            ),
            HavStripMetric(
              icon: Icons.sports_soccer_rounded,
              label: 'Laga',
              value: '${stats.count}',
            ),
          ],
        ),
      ],
    );
  }
}
