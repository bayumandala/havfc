import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/palette.dart';
import '../../core/theme/widgets.dart';
import '../../core/utils/format.dart';
import '../../data/local/database.dart';
import '../../providers.dart';
import '../import_match/import_match_screen.dart';
import '../match_detail/match_detail_screen.dart';
import '../matches/match_tile.dart';

const _fullMonths = [
  'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
  'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember',
];

const _highIntensityMpm = 100.0;

enum _SummaryScope { auto, month, all }

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  _SummaryScope _scope = _SummaryScope.auto;

  @override
  Widget build(BuildContext context) {
    final matchesAsync = ref.watch(matchesProvider);
    final venues = ref.watch(venuesProvider).value ?? const <Venue>[];

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset('assets/images/logo_mark.png', height: 34),
            const SizedBox(width: 10),
            const Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  'Havfc',
                  maxLines: 1,
                  style: TextStyle(
                    fontFamily: 'Plus Jakarta Sans',
                    fontWeight: FontWeight.w700,
                    fontSize: 22,
                    letterSpacing: -0.5,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      body: HavPageBody(
        child: matchesAsync.when(
          loading: () => const Center(
            child: CircularProgressIndicator(color: HavColors.ink),
          ),
          error: (e, _) => HavErrorState(
            title: 'Gagal memuat data pertandingan.',
            detail: '$e',
            onRetry: () => ref.invalidate(matchesProvider),
          ),
          data: (matches) {
            final now = DateTime.now();
            final monthMatches = matches
                .where(
                  (m) =>
                      m.playedAt.toLocal().year == now.year &&
                      m.playedAt.toLocal().month == now.month,
                )
                .toList();

            // Default to all-time when current month has no match yet so the
            // summary never greets returning players with a wall of zeros.
            final showMonth = switch (_scope) {
              _SummaryScope.month => true,
              _SummaryScope.all => false,
              _SummaryScope.auto => monthMatches.isNotEmpty,
            };
            final scopedMatches = showMonth ? monthMatches : matches;
            final summaryStats = _SummaryStats.fromMatches(scopedMatches);
            final allStats = _SummaryStats.fromMatches(matches);
            final trend = matches.take(8).toList().reversed.toList();
            final venueById = {for (final v in venues) v.id: v};
            final previousMatches = matches.length > 1
                ? matches.skip(1).take(3).toList()
                : const <Match>[];
            final monthName = _fullMonths[now.month - 1];

            return RefreshIndicator(
              color: HavColors.ink,
              onRefresh: () async => ref.invalidate(matchesProvider),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                children: [
                  StaggerItem(
                    index: 0,
                    child: _HeroBanner(
                      allStats: allStats,
                      greeting: _greetingForHour(now.hour),
                      onImport: () => _openImport(context),
                    ),
                  ),

                  if (matches.isEmpty) ...[
                    const SizedBox(height: 24),
                    StaggerItem(
                      index: 1,
                      child: const SectionHeader('Cara Mulai'),
                    ),
                    StaggerItem(
                      index: 2,
                      child: const _OnboardingGuideCard(),
                    ),
                  ] else ...[
                    const SizedBox(height: 24),
                    StaggerItem(
                      index: 1,
                      child: SectionHeader(
                        showMonth
                            ? 'Ringkasan $monthName ${now.year}'
                            : 'Ringkasan Semua Waktu',
                        trailing: _ScopeToggle(
                          showMonth: showMonth,
                          onChanged: (isMonth) => setState(
                            () => _scope = isMonth
                                ? _SummaryScope.month
                                : _SummaryScope.all,
                          ),
                        ),
                      ),
                    ),
                    StaggerItem(
                      index: 2,
                      child: _SummaryBento(stats: summaryStats),
                    ),
                    const SizedBox(height: 26),

                    // Pertandingan Terakhir card — preserved as requested.
                    StaggerItem(
                      index: 3,
                      child: const SectionHeader('Pertandingan Terakhir'),
                    ),
                    StaggerItem(
                      index: 4,
                      child: MatchTile(
                        match: matches.first,
                        venueName: matches.first.venueId == null
                            ? null
                            : venueById[matches.first.venueId]?.name,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                MatchDetailScreen(matchId: matches.first.id),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 26),

                    StaggerItem(
                      index: 5,
                      child: const SectionHeader('Tren Work Rate'),
                    ),
                    StaggerItem(
                      index: 6,
                      child: _TrendChartCard(trend: trend),
                    ),

                    if (previousMatches.isNotEmpty) ...[
                      const SizedBox(height: 26),
                      StaggerItem(
                        index: 7,
                        child: SectionHeader(
                          'Riwayat Terbaru',
                          trailing: HavCountPill('${matches.length} total'),
                        ),
                      ),
                      for (var i = 0; i < previousMatches.length; i++) ...[
                        StaggerItem(
                          index: 8 + i,
                          child: MatchTile(
                            match: previousMatches[i],
                            venueName: previousMatches[i].venueId == null
                                ? null
                                : venueById[previousMatches[i].venueId]?.name,
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => MatchDetailScreen(
                                  matchId: previousMatches[i].id,
                                ),
                              ),
                            ),
                          ),
                        ),
                        if (i != previousMatches.length - 1)
                          const SizedBox(height: 12),
                      ],
                    ],
                  ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  static String _greetingForHour(int hour) {
    if (hour < 11) return 'Selamat pagi';
    if (hour < 15) return 'Selamat siang';
    if (hour < 18) return 'Selamat sore';
    return 'Selamat malam';
  }

  void _openImport(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const ImportMatchScreen()),
    );
  }
}

class _SummaryStats {
  final int count;
  final double totalDistanceM;
  final double avgWorkRateMpm;
  final int totalSprints;
  final double peakSpeedKmh;
  final int totalDurationSec;
  final int totalGoals;
  final int totalAssists;
  final double? avgRating;

  const _SummaryStats({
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

  factory _SummaryStats.fromMatches(List<Match> matches) {
    if (matches.isEmpty) {
      return const _SummaryStats(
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

    return _SummaryStats(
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

class _HeroBanner extends StatelessWidget {
  final _SummaryStats allStats;
  final String greeting;
  final VoidCallback onImport;

  const _HeroBanner({
    required this.allStats,
    required this.greeting,
    required this.onImport,
  });

  @override
  Widget build(BuildContext context) {
    final hasMatches = allStats.count > 0;
    final hasContrib = allStats.totalGoals > 0 || allStats.totalAssists > 0;

    return HavHeroCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  greeting,
                  style: const TextStyle(
                    fontFamily: 'Plus Jakarta Sans',
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: HavColors.background,
                    letterSpacing: -0.5,
                    height: 1.15,
                  ),
                ),
              ),
              if (hasMatches) ...[
                const SizedBox(width: 12),
                HavHeroPill(
                  icon: allStats.avgRating != null
                      ? Icons.star_rounded
                      : Icons.sports_soccer_rounded,
                  label: allStats.avgRating != null
                      ? allStats.avgRating!.toStringAsFixed(1)
                      : '${allStats.count} Match',
                ),
              ],
            ],
          ),
          const SizedBox(height: 6),
          Text(
            hasMatches
                ? 'Performa terakumulasi dari ${allStats.count} pertandingan tercatat.'
                : 'Import file .FIT atau .GPX dari jam tangan untuk mulai menganalisis performa bermain.',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 13,
              color: HavColors.background.withValues(alpha: 0.78),
              height: 1.4,
            ),
          ),
          if (hasMatches) ...[
            const SizedBox(height: 18),
            const HavHeroDivider(),
            const SizedBox(height: 14),
            HavHeroStatRow(
              stats: [
                HavHeroStat(
                  label: 'Total Jarak',
                  value:
                      '${(allStats.totalDistanceM / 1000).toStringAsFixed(1)} km',
                ),
                HavHeroStat(
                  label: 'Peak Speed',
                  value: fmtSpeedKmh(allStats.peakSpeedKmh),
                ),
                HavHeroStat(
                  label: hasContrib ? 'Gol / Assist' : 'Durasi Main',
                  value: hasContrib
                      ? '${allStats.totalGoals}G • ${allStats.totalAssists}A'
                      : fmtDuration(allStats.totalDurationSec),
                ),
              ],
            ),
          ] else ...[
            const SizedBox(height: 18),
            BouncyTap(
              child: Material(
                color: HavColors.sage,
                borderRadius: BorderRadius.circular(999),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: onImport,
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.upload_file_rounded,
                          size: 18,
                          color: HavColors.ink,
                        ),
                        SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            'Import File .FIT / .GPX',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: 'Plus Jakarta Sans',
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: HavColors.ink,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _OnboardingGuideCard extends StatelessWidget {
  const _OnboardingGuideCard();

  @override
  Widget build(BuildContext context) {
    return HavCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        children: const [
          _GuideStep(
            icon: Icons.watch_rounded,
            title: 'Ambil file .FIT atau .GPX',
            subtitle: 'Ekspor sesi sepak bola dari Garmin atau jam GPS lain.',
          ),
          Divider(height: 1),
          _GuideStep(
            icon: Icons.stadium_rounded,
            title: 'Kalibrasi lapangan sekali',
            subtitle: 'Tandai 4 sudut venue agar otomatis terdeteksi di laga berikutnya.',
          ),
          Divider(height: 1),
          _GuideStep(
            icon: Icons.insights_rounded,
            title: 'Analisis heatmap & work rate',
            subtitle: 'Seluruh proses berjalan lokal dan siap dipakai offline.',
          ),
        ],
      ),
    );
  }
}

class _GuideStep extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _GuideStep({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          HavIconBadge(icon: icon, size: 38, iconSize: 19, radius: 12),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: theme.textTheme.titleSmall),
                const SizedBox(height: 2),
                Text(subtitle, style: theme.textTheme.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ScopeToggle extends StatelessWidget {
  final bool showMonth;
  final ValueChanged<bool> onChanged;

  const _ScopeToggle({
    required this.showMonth,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: HavColors.border.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _ScopeOption(
            label: 'Bulan ini',
            selected: showMonth,
            onTap: () => onChanged(true),
          ),
          _ScopeOption(
            label: 'Semua',
            selected: !showMonth,
            onTap: () => onChanged(false),
          ),
        ],
      ),
    );
  }
}

class _ScopeOption extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _ScopeOption({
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
        borderRadius: BorderRadius.circular(999),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: selected ? HavColors.surface : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: HavColors.ink.withValues(alpha: 0.08),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Text(
            label,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 11,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              color: selected ? HavColors.ink : HavColors.inkSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class _SummaryBento extends StatelessWidget {
  final _SummaryStats stats;

  const _SummaryBento({required this.stats});

  @override
  Widget build(BuildContext context) {
    final intensityRatio = (stats.avgWorkRateMpm / 115.0).clamp(0.0, 1.0);
    final intensityLabel = stats.count == 0
        ? 'Belum ada laga bulan ini'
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
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Total Jarak',
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: HavColors.inkSecondary,
                              ),
                            ),
                          ),
                          const HavIconBadge(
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
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Avg Work Rate',
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: HavColors.inkSecondary,
                              ),
                            ),
                          ),
                          const HavIconBadge(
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
                      ),
                      const Spacer(),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          value: intensityRatio,
                          minHeight: 5,
                          backgroundColor: HavColors.border,
                          valueColor: AlwaysStoppedAnimation(
                            stats.avgWorkRateMpm >= _highIntensityMpm
                                ? HavColors.positiveInk
                                : HavColors.sage,
                          ),
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        intensityLabel,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: stats.avgWorkRateMpm >= _highIntensityMpm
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
              label: 'Match',
              value: '${stats.count}',
            ),
          ],
        ),
      ],
    );
  }
}

class _TrendChartCard extends StatelessWidget {
  final List<Match> trend;

  const _TrendChartCard({required this.trend});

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
                      getDrawingHorizontalLine: (_) => const FlLine(
                        color: HavColors.border,
                        strokeWidth: 1,
                      ),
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
                        color: HavColors.sage,
                        barWidth: 2.8,
                        isStrokeCapRound: true,
                        dotData: FlDotData(
                          show: true,
                          getDotPainter: (spot, _, _, index) {
                            final isLatest = index == trend.length - 1;
                            return FlDotCirclePainter(
                              radius: isLatest ? 5 : 3.2,
                              color: isLatest
                                  ? HavColors.ink
                                  : HavColors.surface,
                              strokeWidth: isLatest ? 2.5 : 2,
                              strokeColor: HavColors.sage,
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
