import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/palette.dart';
import '../../core/theme/widgets.dart';
import '../../data/local/database.dart';
import '../../providers.dart';
import '../app_update/app_update_widgets.dart';
import '../import_match/import_match_screen.dart';
import '../match_detail/match_detail_screen.dart';
import '../matches/match_tile.dart';
import 'home_hero_banner.dart';
import 'home_onboarding_card.dart';
import 'home_summary_section.dart';
import 'home_trend_chart_card.dart';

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

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  HomeSummaryScope _scope = HomeSummaryScope.auto;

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
              HomeSummaryScope.month => HomeSummaryScope.month,
              HomeSummaryScope.year => HomeSummaryScope.year,
              HomeSummaryScope.all => HomeSummaryScope.all,
              HomeSummaryScope.auto =>
                monthMatches.isNotEmpty
                    ? HomeSummaryScope.month
                    : yearMatches.isNotEmpty
                    ? HomeSummaryScope.year
                    : HomeSummaryScope.all,
            };
            final scopedMatches = switch (effectiveScope) {
              HomeSummaryScope.month => monthMatches,
              HomeSummaryScope.year => yearMatches,
              HomeSummaryScope.all || HomeSummaryScope.auto => matches,
            };
            final summaryStats = HomeSummaryStats.fromMatches(scopedMatches);
            final allStats = HomeSummaryStats.fromMatches(matches);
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
                    child: HomeHeroBanner(
                      allStats: allStats,
                      greeting: _greetingForHour(now.hour),
                      onImport: () => _openImport(context),
                    ),
                  ),

                  if (matches.isEmpty) ...[
                    const SizedBox(height: 24),
                    const StaggerItem(
                      index: 1,
                      child: SectionHeader('Cara Mulai'),
                    ),
                    const StaggerItem(
                      index: 2,
                      child: HomeOnboardingGuideCard(),
                    ),
                  ] else ...[
                    const SizedBox(height: 24),
                    StaggerItem(
                      index: 1,
                      child: HomeSummaryHeader(
                        scope: effectiveScope,
                        periodLabel: switch (effectiveScope) {
                          HomeSummaryScope.month => '$monthName ${now.year}',
                          HomeSummaryScope.year => 'Tahun ${now.year}',
                          HomeSummaryScope.all ||
                          HomeSummaryScope.auto => 'Semua waktu',
                        },
                        scopedCount: scopedMatches.length,
                        onChanged: (scope) => setState(() => _scope = scope),
                      ),
                    ),
                    StaggerItem(
                      index: 2,
                      child: HomeSummaryBento(
                        stats: summaryStats,
                        emptyLabel: switch (effectiveScope) {
                          HomeSummaryScope.month => 'Belum ada laga bulan ini',
                          HomeSummaryScope.year => 'Belum ada laga tahun ini',
                          HomeSummaryScope.all ||
                          HomeSummaryScope.auto => 'Belum ada laga tercatat',
                        },
                      ),
                    ),
                    const SizedBox(height: 26),

                    // Pertandingan Terakhir card — preserved as requested.
                    const StaggerItem(
                      index: 3,
                      child: SectionHeader('Pertandingan Terakhir'),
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

                    const StaggerItem(
                      index: 5,
                      child: SectionHeader('Tren Work Rate'),
                    ),
                    StaggerItem(
                      index: 6,
                      child: HomeTrendChartCard(trend: trend),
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
