import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/palette.dart';
import '../../core/theme/widgets.dart';
import '../../core/utils/format.dart';
import '../../data/local/database.dart';
import '../../providers.dart';
import '../import_match/import_match_screen.dart';
import '../match_detail/match_detail_screen.dart';
import '../matches/match_tile.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final matchesAsync = ref.watch(matchesProvider);
    final venues = ref.watch(venuesProvider).value ?? const <Venue>[];

    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset('assets/images/logo_mark.png', height: 42),
            const SizedBox(width: 8),
            const Text('Havfc'),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openImport(context),
        heroTag: null,
        icon: const Icon(Icons.add),
        label: const Text('Import .FIT'),
      ),
      body: HavPageBody(
        child: matchesAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text('Gagal memuat data: $e')),
          data: (matches) {
            final now = DateTime.now();
            final monthMatches = matches
                .where(
                  (m) =>
                      m.playedAt.toLocal().year == now.year &&
                      m.playedAt.toLocal().month == now.month,
                )
                .toList();
            final monthDistance = monthMatches.fold<double>(
              0,
              (a, m) => a + m.totalDistanceM,
            );
            final avgWorkRate = monthMatches.isEmpty
                ? 0.0
                : monthMatches.fold<double>(0, (a, m) => a + m.workRateMpm) /
                      monthMatches.length;
            final trend = matches.take(8).toList().reversed.toList();
            final venueById = {for (final v in venues) v.id: v};
            final recent = matches.take(3).toList();

            return RefreshIndicator(
              onRefresh: () async => ref.invalidate(matchesProvider),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                children: [
                  Text(
                    'Ringkasan Bulan Ini',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: MetricCard(
                          label: 'MATCH',
                          value: '${monthMatches.length}',
                          sub: 'bulan ini',
                          icon: const Icon(Icons.sports_soccer),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: MetricCard(
                          label: 'TOTAL JARAK',
                          value: fmtKm(monthDistance),
                          sub: 'akumulasi',
                          icon: const Icon(Icons.route),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: MetricCard(
                          label: 'AVG WORK RATE',
                          value: fmtMpm(avgWorkRate),
                          sub: 'meter / menit',
                          icon: const Icon(Icons.timer_outlined),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: MetricCard(
                          label: 'TOTAL SPRINT',
                          value:
                              '${monthMatches.fold<int>(0, (a, m) => a + m.sprintCount)}',
                          sub: 'bulan ini',
                          icon: const Icon(Icons.bolt),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  const SectionHeader('Tren Work Rate'),
                  HavCard(
                    child: trend.length < 2
                        ? Padding(
                            padding: const EdgeInsets.symmetric(vertical: 20),
                            child: Center(
                              child: Text(
                                'Butuh minimal 2 match untuk melihat tren.',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ),
                          )
                        : SizedBox(
                            height: 170,
                            child: Padding(
                              padding: const EdgeInsets.only(top: 12, right: 8),
                              child: LineChart(
                                LineChartData(
                                  minY: 0,
                                  gridData: FlGridData(
                                    show: true,
                                    drawVerticalLine: false,
                                    getDrawingHorizontalLine: (v) =>
                                        const FlLine(
                                          color: HavColors.border,
                                          strokeWidth: 1,
                                        ),
                                  ),
                                  borderData: FlBorderData(show: false),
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
                                        reservedSize: 38,
                                        getTitlesWidget: (value, meta) => Text(
                                          value.toStringAsFixed(0),
                                          style: Theme.of(context)
                                              .textTheme
                                              .labelSmall,
                                        ),
                                      ),
                                    ),
                                    bottomTitles: AxisTitles(
                                      sideTitles: SideTitles(
                                        showTitles: true,
                                        reservedSize: 24,
                                        getTitlesWidget: (value, meta) {
                                          final i = value.toInt();
                                          if (i < 0 || i >= trend.length) {
                                            return const SizedBox.shrink();
                                          }
                                          return Text(
                                            fmtShortDate(trend[i].playedAt),
                                            style: Theme.of(context)
                                                .textTheme
                                                .labelSmall,
                                          );
                                        },
                                      ),
                                    ),
                                  ),
                                  lineBarsData: [
                                    LineChartBarData(
                                      spots: [
                                        for (var i = 0; i < trend.length; i++)
                                          FlSpot(
                                            i.toDouble(),
                                            trend[i].workRateMpm,
                                          ),
                                      ],
                                      isCurved: true,
                                      color: HavColors.sage,
                                      barWidth: 2.5,
                                      dotData: const FlDotData(show: true),
                                      belowBarData: BarAreaData(
                                        show: true,
                                        color: HavColors.sage.withValues(
                                          alpha: 0.16,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                  ),
                  const SizedBox(height: 20),
                  const SectionHeader('Match Terbaru'),
                  if (recent.isEmpty)
                    const EmptyState(
                      icon: Icons.sports_soccer_outlined,
                      title: 'Belum ada pertandingan',
                      message: 'Tekan tombol Import .FIT untuk mulai menganalisis performa.',
                    )
                  else
                    for (final m in recent) ...[
                      MatchTile(
                        match: m,
                        venueName: m.venueId == null
                            ? null
                            : venueById[m.venueId]?.name,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => MatchDetailScreen(matchId: m.id),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  void _openImport(BuildContext context) {
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const ImportMatchScreen()));
  }
}
