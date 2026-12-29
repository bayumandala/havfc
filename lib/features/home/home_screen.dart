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
  final ValueChanged<int>? onTab;
  const HomeScreen({super.key, this.onTab});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  HomeSummaryScope _scope = HomeSummaryScope.auto;

  @override
  Widget build(BuildContext context) {
    final account = widget.onTab == null
        ? null
        : ref.watch(accountProvider).value;
    final syncing =
        widget.onTab != null && ref.watch(syncControllerProvider).isLoading;
    final matchesAsync = ref.watch(matchesProvider);
    final venues = ref.watch(venuesProvider).value ?? const <Venue>[];

    return Scaffold(
      appBar: AppBar(
        actions: [
          if (widget.onTab != null)
            IconButton(
              tooltip: 'Profil',
              onPressed: () => widget.onTab!(3),
              icon: Badge(
                isLabelVisible: syncing,
                backgroundColor: HavColors.sage,
                child: CircleAvatar(
                  radius: 17,
                  backgroundColor: HavColors.sage.withValues(alpha: 0.22),
                  foregroundImage: account?.avatarUrl == null
                      ? null
                      : NetworkImage(account!.avatarUrl!),
                  child: Icon(
                    Icons.person_outline_rounded,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
              ),
            ),
          const SizedBox(width: 8),
        ],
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
          loading: () => const HavSkeleton(),
          error: (e, _) => HavErrorState(
            title: 'Gagal memuat data pertandingan.',
            detail: 'Muat ulang untuk mencoba lagi.',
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
            final previous = HomeSummaryStats.fromMatches(
              matches.where((m) {
                final date = m.playedAt.toLocal();
                final last = DateTime(now.year, now.month - 1);
                return switch (effectiveScope) {
                  HomeSummaryScope.month =>
                    date.month == last.month && date.year == last.year,
                  HomeSummaryScope.year => date.year == now.year - 1,
                  _ => false,
                };
              }).toList(),
            );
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
                      greeting: [
                        _greetingForHour(now.hour),
                        if (account?.displayName?.trim().isNotEmpty == true)
                          account!.displayName!.trim().split(' ').first,
                      ].join(', '),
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
                    if (previous.totalDistanceM > 0 && summaryStats.count > 0)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          'Jarak ${(100 * (summaryStats.totalDistanceM / previous.totalDistanceM - 1)).toStringAsFixed(1)}% dibanding ${effectiveScope == HomeSummaryScope.month ? 'bulan' : 'tahun'} lalu',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                    const SizedBox(height: 24),

                    const StaggerItem(
                      index: 3,
                      child: SectionHeader('Pertandingan Terakhir'),
                    ),
                    StaggerItem(
                      index: 4,
                      child: MatchTile(
                        featured: true,
                        match: matches.first,
                        venueName: matches.first.venueId == null
                            ? null
                            : venueById[matches.first.venueId]?.name,
                        onTap: () {
                          final latest = matches.first;
                          final cache = ref
                              .read(thumbnailProvider(latest))
                              .value;
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => MatchDetailScreen(
                                matchId: latest.id,
                                initialCache: cache,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 24),

                    const StaggerItem(
                      index: 5,
                      child: SectionHeader('Tren performa'),
                    ),
                    StaggerItem(
                      index: 6,
                      child: HomeTrendChartCard(trend: trend),
                    ),

                    if (previousMatches.isNotEmpty) ...[
                      const SizedBox(height: 24),
                      StaggerItem(
                        index: 7,
                        child: SectionHeader(
                          'Riwayat Terbaru',
                          trailing: widget.onTab == null
                              ? null
                              : TextButton(
                                  onPressed: () => widget.onTab!(1),
                                  child: const Text('Lihat semua'),
                                ),
                        ),
                      ),
                      for (var i = 0; i < previousMatches.length; i++) ...[
                        StaggerItem(
                          index: 8 + i,
                          child: MatchTile(
                            compact: true,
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
