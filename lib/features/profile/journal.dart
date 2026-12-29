import 'package:material_ui/material_ui.dart';

import '../../core/constants/palette.dart';
import '../../core/theme/widgets.dart';
import '../../core/utils/format.dart';
import '../../data/local/database.dart';
import '../../providers.dart';
import '../match_detail/match_detail_screen.dart';

class PlayerJournal extends StatefulWidget {
  final List<Match> matches;
  const PlayerJournal({super.key, required this.matches});
  @override
  State<PlayerJournal> createState() => _PlayerJournalState();
}

class _PlayerJournalState extends State<PlayerJournal> {
  late DateTime month = DateUtils.dateOnly(
    widget.matches.first.playedAt.toLocal(),
  );
  bool annual = false;

  @override
  Widget build(BuildContext context) {
    final games = widget.matches;
    final records = <String, num Function(Match)>{
      'Jarak': (m) => m.totalDistanceM,
      'Top Speed': (m) => m.topSpeedKmh,
      'Sprint': (m) => m.sprintCount,
      'Work Rate': (m) => m.workRateMpm,
      if (games.any((m) => m.rating != null)) 'Rating': (m) => m.rating ?? 0,
    };
    final period = games.where((m) {
      final date = m.playedAt.toLocal();
      return date.year == month.year && (annual || date.month == month.month);
    }).toList();
    final distance = period.fold<double>(0, (sum, m) => sum + m.totalDistanceM);
    final label = annual
        ? 'Musim ${month.year}'
        : MaterialLocalizations.of(context).formatMonthYear(month);
    final recap =
        'Havfc · $label\n${period.length} laga · ${fmtKm(distance)} · ${period.fold<int>(0, (sum, m) => sum + m.sprintCount)} sprint';
    final start = DateTime(month.year, month.month);
    final activeDays = period.map((m) => m.playedAt.toLocal().day).toSet();
    final next = annual
        ? DateTime(month.year + 1)
        : DateTime(month.year, month.month + 1);
    void open(Match m) => Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => MatchDetailScreen(matchId: m.id)),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader('Rekor pribadi'),
        HavCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              for (final entry in records.entries)
                Builder(
                  builder: (context) {
                    final best = games.reduce(
                      (a, b) => entry.value(a) >= entry.value(b) ? a : b,
                    );
                    final value = switch (entry.key) {
                      'Jarak' => fmtKm(best.totalDistanceM),
                      'Top Speed' => fmtSpeedKmh(best.topSpeedKmh),
                      'Work Rate' => fmtMpm(best.workRateMpm),
                      'Rating' => '${best.rating}/10',
                      _ => '${best.sprintCount}×',
                    };
                    return ListTile(
                      title: Text(entry.key),
                      subtitle: Text(fmtDate(best.playedAt)),
                      trailing: Text(
                        value,
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      onTap: () => open(best),
                    );
                  },
                ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        const SectionHeader('Kalender aktivitas'),
        HavCard(
          child: Column(
            children: [
              SegmentedButton<bool>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: false, label: Text('Bulan')),
                  ButtonSegment(value: true, label: Text('Musim')),
                ],
                selected: {annual},
                onSelectionChanged: (v) => setState(() => annual = v.single),
              ),
              Row(
                children: [
                  IconButton(
                    tooltip: 'Sebelumnya',
                    onPressed: () => setState(
                      () => month = DateTime(
                        month.year,
                        month.month - (annual ? 12 : 1),
                      ),
                    ),
                    icon: const Icon(Icons.chevron_left),
                  ),
                  Expanded(child: Text(label, textAlign: TextAlign.center)),
                  IconButton(
                    tooltip: 'Berikutnya',
                    onPressed: next.isAfter(DateTime.now())
                        ? null
                        : () => setState(() => month = next),
                    icon: const Icon(Icons.chevron_right),
                  ),
                ],
              ),
              if (!annual)
                Table(
                  children: [
                    const TableRow(
                      children: [
                        Center(child: Text('S')),
                        Center(child: Text('S')),
                        Center(child: Text('R')),
                        Center(child: Text('K')),
                        Center(child: Text('J')),
                        Center(child: Text('S')),
                        Center(child: Text('M')),
                      ],
                    ),
                    for (
                      var week = 0;
                      week * 7 <
                          DateUtils.getDaysInMonth(month.year, month.month) +
                              start.weekday -
                              1;
                      week++
                    )
                      TableRow(
                        children: [
                          for (var column = 0; column < 7; column++)
                            Builder(
                              builder: (context) {
                                final day =
                                    week * 7 + column - start.weekday + 2;
                                if (day < 1 ||
                                    day >
                                        DateUtils.getDaysInMonth(
                                          month.year,
                                          month.month,
                                        )) {
                                  return const SizedBox.shrink();
                                }
                                final active = activeDays.contains(day);
                                return Semantics(
                                  label: active ? '$day, ada laga' : '$day',
                                  excludeSemantics: true,
                                  child: Container(
                                    alignment: Alignment.center,
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      color: active ? HavColors.sage : null,
                                      shape: BoxShape.circle,
                                    ),
                                    child: Text(
                                      '$day',
                                      style: TextStyle(
                                        color: active
                                            ? HavColors.ink
                                            : Theme.of(context)
                                                  .colorScheme
                                                  .onSurface,
                                        fontWeight: active
                                            ? FontWeight.bold
                                            : FontWeight.normal,
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                        ],
                      ),
                  ],
                ),
              Text(
                period.isEmpty
                    ? 'Belum ada laga pada periode ini'
                    : recap.split('\n').last,
                textAlign: TextAlign.center,
              ),
              if (period.isNotEmpty && RecapShare.supported)
                TextButton.icon(
                  icon: const Icon(Icons.share_outlined),
                  label: const Text('Bagikan rekap'),
                  onPressed: () async {
                    try {
                      await RecapShare.send(recap);
                    } catch (_) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Rekap belum dapat dibagikan.'),
                          ),
                        );
                      }
                    }
                  },
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        LinearProgressIndicator(
          value: games.length % 10 / 10,
          color: HavColors.positiveInk,
          backgroundColor: HavColors.border,
        ),
        const SizedBox(height: 8),
        Text(
          '${games.length} laga tercatat · ${10 - games.length % 10} lagi menuju ${(games.length ~/ 10 + 1) * 10} laga',
        ),
        const SizedBox(height: 24),
      ],
    );
  }
}
