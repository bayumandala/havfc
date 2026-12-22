import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/palette.dart';
import '../../core/theme/widgets.dart';
import '../../core/utils/format.dart';
import '../../data/local/database.dart';
import '../../providers.dart';
import '../app_update/app_update_widgets.dart';
import '../import_match/import_match_screen.dart';
import '../match_detail/match_detail_screen.dart';
import '../matches/match_tile.dart';

const _fullMonths = [
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];

const _highIntensityMpm = 100.0;

// Resolved scopes are ordered month/year/all so [index] maps to tab position.
enum _SummaryScope { month, year, all, auto }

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
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(
            height: 1,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  HavColors.sage.withValues(alpha: 0.0),
                  HavColors.sage.withValues(alpha: 0.55),
                  HavColors.border.withValues(alpha: 0.0),
                ],
              ),
            ),
          ),
        ),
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
      body: _HomeBody(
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
            final yearMatches = matches
                .where((m) => m.playedAt.toLocal().year == now.year)
                .toList();

            // Auto falls back month -> year -> all-time so the summary never
            // greets returning players with a wall of zeros.
            final effectiveScope = switch (_scope) {
              _SummaryScope.month => _SummaryScope.month,
              _SummaryScope.year => _SummaryScope.year,
              _SummaryScope.all => _SummaryScope.all,
              _SummaryScope.auto =>
                monthMatches.isNotEmpty
                    ? _SummaryScope.month
                    : yearMatches.isNotEmpty
                    ? _SummaryScope.year
                    : _SummaryScope.all,
            };
            final scopedMatches = switch (effectiveScope) {
              _SummaryScope.month => monthMatches,
              _SummaryScope.year => yearMatches,
              _SummaryScope.all || _SummaryScope.auto => matches,
            };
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
                    StaggerItem(index: 2, child: const _OnboardingGuideCard()),
                  ] else ...[
                    const SizedBox(height: 24),
                    StaggerItem(
                      index: 1,
                      child: _SummaryHeader(
                        scope: effectiveScope,
                        periodLabel: switch (effectiveScope) {
                          _SummaryScope.month => '$monthName ${now.year}',
                          _SummaryScope.year => 'Tahun ${now.year}',
                          _SummaryScope.all ||
                          _SummaryScope.auto => 'Semua waktu',
                        },
                        scopedCount: scopedMatches.length,
                        onChanged: (scope) => setState(() => _scope = scope),
                      ),
                    ),
                    StaggerItem(
                      index: 2,
                      child: _SummaryBento(
                        stats: summaryStats,
                        emptyLabel: switch (effectiveScope) {
                          _SummaryScope.month => 'Belum ada laga bulan ini',
                          _SummaryScope.year => 'Belum ada laga tahun ini',
                          _SummaryScope.all ||
                          _SummaryScope.auto => 'Belum ada laga tercatat',
                        },
                      ),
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
                    StaggerItem(index: 6, child: _TrendChartCard(trend: trend)),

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
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const ImportMatchScreen()));
  }
}

class _HomeBody extends StatelessWidget {
  const _HomeBody({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        children: [
          const HavPageBody(child: HomeUpdateBanner()),
          Expanded(child: HavPageBody(child: child)),
        ],
      ),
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
      child: const Column(
        children: [
          _GuideStep(
            step: '01',
            icon: Icons.watch_rounded,
            title: 'Ambil file .FIT atau .GPX',
            subtitle: 'Ekspor sesi sepak bola dari Garmin atau jam GPS lain.',
          ),
          _DottedConnector(),
          _GuideStep(
            step: '02',
            icon: Icons.stadium_rounded,
            title: 'Kalibrasi lapangan sekali',
            subtitle: 'Tandai 4 sudut venue agar otomatis terdeteksi di laga berikutnya.',
          ),
          _DottedConnector(),
          _GuideStep(
            step: '03',
            icon: Icons.insights_rounded,
            title: 'Analisis heatmap & work rate',
            subtitle: 'Seluruh proses berjalan lokal dan siap dipakai offline.',
          ),
        ],
      ),
    );
  }
}

/// Vertical dotted trail linking onboarding steps.
class _DottedConnector extends StatelessWidget {
  const _DottedConnector();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 34),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Column(
          children: [
            for (var i = 0; i < 3; i++)
              Container(
                width: 3,
                height: 3,
                margin: const EdgeInsets.only(bottom: 3),
                decoration: BoxDecoration(
                  color: HavColors.sage.withValues(alpha: 0.55),
                  shape: BoxShape.circle,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _GuideStep extends StatelessWidget {
  final String step;
  final IconData icon;
  final String title;
  final String subtitle;

  const _GuideStep({
    required this.step,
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
          Stack(
            clipBehavior: Clip.none,
            children: [
              HavIconBadge(icon: icon, size: 38, iconSize: 19, radius: 12),
              Positioned(
                right: -6,
                top: -6,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    color: HavColors.ink,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: HavColors.sage, width: 1),
                  ),
                  child: Text(
                    step,
                    style: const TextStyle(
                      fontFamily: 'Plus Jakarta Sans',
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                      color: HavColors.sage,
                      fontFeatures: [ui.FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ),
            ],
          ),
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

/// Header for the summary bento: underline tabs, then the active period
/// label swinging up from its bottom hinge above a divider line.
class _SummaryHeader extends StatelessWidget {
  final _SummaryScope scope;
  final String periodLabel;
  final int scopedCount;
  final ValueChanged<_SummaryScope> onChanged;

  const _SummaryHeader({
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
                      color: HavColors.inkSecondary,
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
    const style = TextStyle(
      fontFamily: 'Plus Jakarta Sans',
      fontSize: 19,
      fontWeight: FontWeight.w700,
      color: HavColors.ink,
      letterSpacing: -0.4,
      height: 1.1,
    );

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

/// Underline tabs: three equal 46dp targets with a sliding ink indicator.
class _ScopeTabs extends StatelessWidget {
  final _SummaryScope scope;
  final ValueChanged<_SummaryScope> onChanged;

  const _ScopeTabs({required this.scope, required this.onChanged});

  static const _tabs = [
    (_SummaryScope.month, 'Bulan ini'),
    (_SummaryScope.year, 'Tahun ini'),
    (_SummaryScope.all, 'Semua'),
  ];

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: 'Periode ringkasan',
      child: SizedBox(
        height: 46,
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
                        color: HavColors.ink,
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

  void _select(_SummaryScope tabScope) {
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
              color: selected ? HavColors.ink : HavColors.inkSecondary,
              height: 1,
            ),
            child: Text(label),
          ),
        ),
      ),
    );
  }
}

class _SummaryBento extends StatelessWidget {
  final _SummaryStats stats;
  final String emptyLabel;

  const _SummaryBento({required this.stats, required this.emptyLabel});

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
