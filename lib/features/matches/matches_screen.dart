import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/palette.dart';
import '../../core/theme/widgets.dart';
import '../../core/utils/format.dart';
import '../../data/local/database.dart';
import '../../providers.dart';
import '../import_match/import_match_screen.dart';
import '../match_detail/match_detail_screen.dart';
import 'match_tile.dart';

const _shortMonths = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

enum _Period { month, year, all }

class MatchesScreen extends ConsumerStatefulWidget {
  const MatchesScreen({super.key});

  @override
  ConsumerState<MatchesScreen> createState() => _MatchesScreenState();
}

class _MatchesScreenState extends ConsumerState<MatchesScreen> {
  String _query = '';
  String? _result;
  String? _venueId;
  String _sort = 'Terbaru';
  bool _compact = false;
  _Period _period = _Period.month;
  // Cursor period anchor: year+month currently shown for month/year scopes.
  // Never moves past the current month/year (enforced by canNext).
  late DateTime _cursor = _monthStart(DateTime.now());

  static DateTime _monthStart(DateTime d) => DateTime(d.year, d.month);

  DateTime get _periodStart {
    final local = _cursor.toLocal();
    return switch (_period) {
      _Period.month => DateTime(local.year, local.month),
      _Period.year => DateTime(local.year),
      _Period.all => DateTime(1970),
    };
  }

  bool _inPeriod(Match m) {
    final d = m.playedAt.toLocal();
    final c = _cursor;
    return switch (_period) {
      _Period.month => d.year == c.year && d.month == c.month,
      _Period.year => d.year == c.year,
      _Period.all => true,
    };
  }

  String get _periodLabel {
    final c = _cursor;
    return switch (_period) {
      _Period.month =>
        '${_shortMonths[c.month - 1]}\n${(c.year % 100).toString().padLeft(2, '0')}',
      _Period.year =>
        '${c.year ~/ 100}\n${(c.year % 100).toString().padLeft(2, '0')}',
      _Period.all => '∞',
    };
  }

  bool _canPrev(List<Match> matches) {
    if (_period == _Period.all || matches.isEmpty) return false;
    final start = _periodStart;
    return matches.any((m) => m.playedAt.toLocal().isBefore(start));
  }

  bool _canNext() {
    if (_period == _Period.all) return false;
    final now = DateTime.now();
    return switch (_period) {
      _Period.month =>
        _cursor.year < now.year ||
            (_cursor.year == now.year && _cursor.month < now.month),
      _Period.year => _cursor.year < now.year,
      _Period.all => false,
    };
  }

  void _shift(int delta) {
    setState(() {
      _cursor = switch (_period) {
        _Period.month => DateTime(_cursor.year, _cursor.month + delta),
        _Period.year => DateTime(_cursor.year + delta, _cursor.month),
        _Period.all => _cursor,
      };
    });
  }

  void _openImport(BuildContext context) {
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const ImportMatchScreen()));
  }

  @override
  Widget build(BuildContext context) {
    final matchesAsync = ref.watch(matchesProvider);
    final venues = ref.watch(venuesProvider).value ?? const <Venue>[];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Laga'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: HavActionPill(
              icon: Icons.add_rounded,
              label: 'Impor',
              tooltip: 'Impor pertandingan',
              onTap: () => _openImport(context),
            ),
          ),
        ],
      ),
      body: HavPageBody(
        child: matchesAsync.when(
          loading: () => const HavSkeleton(),
          error: (e, _) => HavErrorState(
            title: 'Gagal memuat daftar match.',
            detail: 'Muat ulang untuk mencoba lagi.',
            onRetry: () => ref.invalidate(matchesProvider),
          ),
          data: (matches) {
            final venueById = {for (final v in venues) v.id: v};
            final scored = matches.where((m) => m.hasScore).toList();
            final visible = matches.where((m) {
              final venue = venueById[m.venueId]?.name ?? '';
              return (_result == null || m.result == _result) &&
                  (_venueId == null ||
                      !venueById.containsKey(_venueId) ||
                      m.venueId == _venueId) &&
                  '${m.title} $venue'.toLowerCase().contains(_query);
            }).toList();
            if (_sort != 'Terbaru') {
              visible.sort(
                (a, b) => switch (_sort) {
                  'Jarak' => b.totalDistanceM.compareTo(a.totalDistanceM),
                  'Top Speed' => b.topSpeedKmh.compareTo(a.topSpeedKmh),
                  'Sprint' => b.sprintCount.compareTo(a.sprintCount),
                  _ => b.workRateMpm.compareTo(a.workRateMpm),
                },
              );
            }
            final counts = <String, int>{};
            for (final m in visible) {
              counts.update(_monthLabel(m), (n) => n + 1, ifAbsent: () => 1);
            }
            final scoped = matches.where(_inPeriod).toList();

            // All-time team results for the hero. Deliberately physical-free:
            // Home hero already covers distance/speed/personal output.
            var allWins = 0;
            var allGoalsFor = 0;
            var allGoalsAgainst = 0;
            for (final m in matches) {
              allGoalsFor += m.scoreFor;
              allGoalsAgainst += m.scoreAgainst;
              if (m.scoreFor > m.scoreAgainst) allWins++;
            }
            final winRate = scored.isEmpty
                ? 0
                : (allWins * 100 / scored.length).round();
            // matches are playedAt desc; reverse the newest-5 slice so the
            // latest match reads last (rightmost).
            final form = scored.take(5).toList().reversed;
            final draws = scored
                .where((m) => m.scoreFor == m.scoreAgainst)
                .length;
            final losses = scored.length - allWins - draws;
            return RefreshIndicator(
              color: HavColors.ink,
              onRefresh: () async => ref.invalidate(matchesProvider),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                children: [
                  StaggerItem(
                    index: 0,
                    child: HavHeroCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Arsip Pertandingan',
                                  style: const TextStyle(
                                    fontFamily: 'Plus Jakarta Sans',
                                    fontSize: 22,
                                    fontWeight: FontWeight.w700,
                                    color: HavColors.background,
                                    letterSpacing: -0.4,
                                  ),
                                ),
                              ),
                              HavHeroPill(
                                icon: Icons.sports_soccer_rounded,
                                label: '${matches.length} laga',
                              ),
                            ],
                          ),
                          const SizedBox(height: 5),
                          Text(
                            matches.isEmpty
                                ? 'Semua sesi sepak bola yang kamu impor akan tercatat rapi di sini.'
                                : '${scored.length} laga dengan skor · M menang, S seri, K kalah',
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 13,
                              color: HavColors.background.withValues(
                                alpha: 0.78,
                              ),
                            ),
                          ),
                          if (matches.isNotEmpty) ...[
                            const SizedBox(height: 16),
                            const HavHeroDivider(),
                            const SizedBox(height: 12),
                            HavHeroStatRow(
                              stats: [
                                HavHeroStat(
                                  label: 'Win Rate',
                                  value: scored.isEmpty ? '—' : '$winRate%',
                                ),
                                HavHeroStat(
                                  label: 'Gol-Bobol',
                                  value: '$allGoalsFor : $allGoalsAgainst',
                                ),
                                HavHeroStat(
                                  label: 'Hasil M / S / K',
                                  value: '$allWins / $draws / $losses',
                                ),
                              ],
                            ),
                            if (scored.isNotEmpty) ...[
                              const SizedBox(height: 16),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: Row(
                                  children: [
                                    for (final (count, color) in [
                                      (allWins, HavColors.sage),
                                      (draws, HavColors.heatMid),
                                      (losses, HavColors.heatHigh),
                                    ])
                                      if (count > 0)
                                        Expanded(
                                          flex: count,
                                          child: Container(
                                            height: 6,
                                            color: color,
                                          ),
                                        ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 12),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(
                                    'Terakhir',
                                    style: Theme.of(context).textTheme.bodySmall
                                        ?.copyWith(color: HavColors.background),
                                  ),
                                  for (final game in form)
                                    Semantics(
                                      label: game.result,
                                      excludeSemantics: true,
                                      child: CircleAvatar(
                                        radius: 14,
                                        backgroundColor: switch (game.result) {
                                          'Menang' => HavColors.sage,
                                          'Seri' => HavColors.heatMid,
                                          _ => HavColors.heatHigh,
                                        },
                                        child: Text(
                                          game.result[0],
                                          style: const TextStyle(
                                            color: HavColors.ink,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ],
                        ],
                      ),
                    ),
                  ),
                  if (matches.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    StaggerItem(
                      index: 1,
                      child: _SummaryPanel(
                        period: _period,
                        periodLabel: _periodLabel,
                        scoped: scoped,
                        canPrev: _canPrev(matches),
                        canNext: _canNext(),
                        onPeriod: (p) => setState(() => _period = p),
                        onPrev: () => _shift(-1),
                        onNext: () => _shift(1),
                      ),
                    ),
                  ],
                  const SizedBox(height: 22),
                  if (matches.isEmpty)
                    StaggerItem(
                      index: 2,
                      child: HavCard(
                        padding: EdgeInsets.zero,
                        child: EmptyState(
                          icon: Icons.sports_soccer_rounded,
                          title: 'Belum ada pertandingan',
                          message: 'Tekan tombol Impor di kanan atas untuk menambahkan pertandingan pertamamu.',
                        ),
                      ),
                    )
                  else ...[
                    SectionHeader(
                      'Daftar Pertandingan',
                      trailing: HavCountPill('${visible.length} laga'),
                    ),
                    TextField(
                      decoration: const InputDecoration(
                        prefixIcon: Icon(Icons.search),
                        hintText: 'Cari laga atau lapangan',
                      ),
                      onChanged: (value) =>
                          setState(() => _query = value.trim().toLowerCase()),
                    ),
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      children: [
                        PopupMenuButton<String>(
                          tooltip: 'Hasil',
                          onSelected: (v) => setState(
                            () => _result = v == 'Semua hasil' ? null : v,
                          ),
                          itemBuilder: (_) => [
                            for (final v in [
                              'Semua hasil',
                              'Menang',
                              'Seri',
                              'Kalah',
                              'Tanpa skor',
                            ])
                              PopupMenuItem(value: v, child: Text(v)),
                          ],
                          child: Chip(
                            label: Text(_result ?? 'Hasil'),
                            avatar: const Icon(Icons.filter_list),
                          ),
                        ),
                        PopupMenuButton<String>(
                          tooltip: 'Lapangan',
                          onSelected: (v) =>
                              setState(() => _venueId = v.isEmpty ? null : v),
                          itemBuilder: (_) => [
                            const PopupMenuItem(
                              value: '',
                              child: Text('Semua lapangan'),
                            ),
                            for (final v in venues)
                              PopupMenuItem(value: v.id, child: Text(v.name)),
                          ],
                          child: Chip(
                            label: Text(
                              venueById[_venueId]?.name ?? 'Lapangan',
                              overflow: TextOverflow.ellipsis,
                            ),
                            avatar: const Icon(Icons.stadium_outlined),
                          ),
                        ),
                        PopupMenuButton<String>(
                          tooltip: 'Urutkan',
                          onSelected: (v) => setState(() => _sort = v),
                          itemBuilder: (_) => [
                            for (final v in [
                              'Terbaru',
                              'Jarak',
                              'Sprint',
                              'Top Speed',
                              'Work Rate',
                            ])
                              PopupMenuItem(value: v, child: Text(v)),
                          ],
                          child: Chip(
                            label: Text(_sort),
                            avatar: const Icon(Icons.sort),
                          ),
                        ),
                        IconButton(
                          tooltip: _compact
                              ? 'Tampilan lengkap'
                              : 'Tampilan ringkas',
                          onPressed: () => setState(() => _compact = !_compact),
                          icon: Icon(
                            _compact
                                ? Icons.view_agenda_outlined
                                : Icons.view_list_outlined,
                          ),
                        ),
                      ],
                    ),
                    if (visible.isEmpty)
                      const HavNoticeBanner(
                        message: 'Tidak ada laga yang cocok. Coba ubah pencarian atau filter.',
                      ),
                    if (visible.length >= 2) _Comparison(matches: visible),
                    for (var i = 0; i < visible.length; i++) ...[
                      if (_sort == 'Terbaru' &&
                          (i == 0 ||
                              _monthLabel(visible[i]) !=
                                  _monthLabel(visible[i - 1])))
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: Text(
                            '${_monthLabel(visible[i])} · ${counts[_monthLabel(visible[i])]} laga',
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                        ),
                      MatchTile(
                        match: visible[i],
                        compact: _compact,
                        venueName: venueById[visible[i].venueId]?.name,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                MatchDetailScreen(matchId: visible[i].id),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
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
}

/// Period summary: Bulan ini / Tahun ini / Semua, with ‹ › pager for
/// month/year scopes. Stats derive from scoreFor/scoreAgainst (team score).
class _SummaryPanel extends StatelessWidget {
  final _Period period;
  final String periodLabel;
  final List<Match> scoped;
  final bool canPrev;
  final bool canNext;
  final ValueChanged<_Period> onPeriod;
  final VoidCallback onPrev;
  final VoidCallback onNext;

  const _SummaryPanel({
    required this.period,
    required this.periodLabel,
    required this.scoped,
    required this.canPrev,
    required this.canNext,
    required this.onPeriod,
    required this.onPrev,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    var wins = 0;
    var draws = 0;
    var losses = 0;
    var goalsFor = 0;
    var goalsAgainst = 0;
    for (final m in scoped) {
      if (!m.hasScore) continue;
      goalsFor += m.scoreFor;
      goalsAgainst += m.scoreAgainst;
      if (m.scoreFor > m.scoreAgainst) {
        wins++;
      } else if (m.scoreFor < m.scoreAgainst) {
        losses++;
      } else {
        draws++;
      }
    }

    return HavCard(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const HavIconBadge(
                icon: Icons.insights_rounded,
                size: 38,
                iconSize: 19,
                radius: 12,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Rekap\nPertandingan',
                  style: theme.textTheme.titleMedium?.copyWith(height: 1.12),
                  maxLines: 2,
                ),
              ),
              _PagerButton(
                key: const ValueKey('summary-period-prev'),
                icon: Icons.chevron_left_rounded,
                tooltip: switch (period) {
                  _Period.month => 'Bulan sebelumnya',
                  _Period.year => 'Tahun sebelumnya',
                  _Period.all => 'Semua waktu',
                },
                enabled: canPrev,
                onTap: () {
                  HapticFeedback.selectionClick();
                  onPrev();
                },
              ),
              SizedBox(
                width: 34,
                child: Text(
                  periodLabel,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  semanticsLabel: periodLabel.replaceAll('\n', ' '),
                  style: const TextStyle(
                    fontFamily: 'Plus Jakarta Sans',
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    height: 1.05,
                  ),
                ),
              ),
              _PagerButton(
                key: const ValueKey('summary-period-next'),
                icon: Icons.chevron_right_rounded,
                tooltip: switch (period) {
                  _Period.month => 'Bulan berikutnya',
                  _Period.year => 'Tahun berikutnya',
                  _Period.all => 'Semua waktu',
                },
                enabled: canNext,
                onTap: () {
                  HapticFeedback.selectionClick();
                  onNext();
                },
              ),
            ],
          ),
          const SizedBox(height: 12),
          _PeriodTabs(period: period, onChanged: onPeriod),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _StatTile(
                  label: 'Menang',
                  value: wins,
                  icon: Icons.emoji_events_rounded,
                  backgroundColor: const Color(0xFFD1E7DD),
                  foregroundColor: const Color(0xFF0F5132),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _StatTile(
                  label: 'Seri',
                  value: draws,
                  icon: Icons.handshake_rounded,
                  backgroundColor: const Color(0xFFFFF3CD),
                  foregroundColor: const Color(0xFF664D03),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _StatTile(
                  label: 'Kalah',
                  value: losses,
                  icon: Icons.thumb_down_rounded,
                  backgroundColor: const Color(0xFFF8D7DA),
                  foregroundColor: const Color(0xFF842029),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _StatTile(
                  label: 'Tanding',
                  value: scoped.length,
                  // Whistle: no Material whistle icon, painter fallback below.
                  icon: null,
                  backgroundColor: HavColors.sage.withValues(alpha: 0.2),
                  foregroundColor: theme.brightness == Brightness.dark
                      ? HavColors.sage
                      : HavColors.positiveInk,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _StatTile(
                  label: 'Gol',
                  value: goalsFor,
                  icon: Icons.sports_soccer_rounded,
                  backgroundColor: HavColors.sage.withValues(alpha: 0.2),
                  foregroundColor: theme.brightness == Brightness.dark
                      ? HavColors.sage
                      : HavColors.positiveInk,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _StatTile(
                  label: 'Bobol',
                  value: goalsAgainst,
                  icon: Icons.shield_outlined,
                  backgroundColor: HavColors.sage.withValues(alpha: 0.2),
                  foregroundColor: theme.brightness == Brightness.dark
                      ? HavColors.sage
                      : HavColors.positiveInk,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PagerButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final bool enabled;
  final VoidCallback onTap;

  const _PagerButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: enabled,
      label: tooltip,
      child: BouncyTap(
        pressedScale: 0.95,
        onTap: enabled ? onTap : null,
        child: Tooltip(
          message: tooltip,
          child: SizedBox(
            width: 32,
            height: 40,
            child: Center(
              child: Icon(
                icon,
                size: 22,
                color: enabled
                    ? Theme.of(context).colorScheme.onSurface
                    : Theme.of(context).disabledColor,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Tinted bento tile with a large count-up number, mirroring the Home
/// summary bento (HavUnitNumber animate).
class _StatTile extends StatelessWidget {
  final String label;
  final int value;
  // Null renders the whistle painter (no Material whistle icon exists).
  final IconData? icon;
  final Color backgroundColor;
  final Color foregroundColor;

  const _StatTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.backgroundColor,
    required this.foregroundColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (icon != null)
                Icon(icon, size: 16, color: foregroundColor)
              else
                CustomPaint(
                  size: const Size(16, 16),
                  painter: _WhistlePainter(foregroundColor),
                ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label.toUpperCase(),
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                    color: foregroundColor,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Semantics(
            label: '$label $value',
            child: ExcludeSemantics(
              child: HavUnitNumber(
                value: '$value',
                unit: '',
                fontSize: 28,
                animate: true,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Side-profile whistle silhouette (mouthpiece + round chamber with hole),
/// drawn on a 24-unit canvas scaled to the 16px tile icon.
class _WhistlePainter extends CustomPainter {
  final Color color;

  const _WhistlePainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    final scale = size.width / 24;
    canvas.scale(scale);

    // Mouthpiece tube bending into the chamber.
    final tube = Path()
      ..moveTo(2, 8)
      ..lineTo(12, 8)
      ..lineTo(12, 11.5)
      ..lineTo(7, 11.5)
      ..lineTo(7, 15)
      ..lineTo(2, 15)
      ..close();
    canvas.drawPath(tube, paint);

    // Round chamber with a punched hole (even-odd).
    final body = Path()
      ..fillType = PathFillType.evenOdd
      ..addOval(Rect.fromCircle(center: const Offset(15, 15), radius: 7))
      ..addOval(Rect.fromCircle(center: const Offset(15, 12), radius: 2.2));
    canvas.drawPath(body, paint);
  }

  @override
  bool shouldRepaint(_WhistlePainter oldDelegate) => oldDelegate.color != color;
}

/// Underline tabs identical to Home `_ScopeTabs`: three equal 46dp targets
/// with a sliding ink indicator.
class _PeriodTabs extends StatelessWidget {
  final _Period period;
  final ValueChanged<_Period> onChanged;

  const _PeriodTabs({required this.period, required this.onChanged});

  static const _tabs = [
    (_Period.month, 'Bulan ini'),
    (_Period.year, 'Tahun ini'),
    (_Period.all, 'Semua'),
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
                      for (final (tabPeriod, label) in _tabs)
                        Expanded(
                          child: _PeriodTab(
                            label: label,
                            selected: tabPeriod == period,
                            onTap: () => _select(tabPeriod),
                          ),
                        ),
                    ],
                  ),
                  AnimatedPositioned(
                    left: period.index * segmentWidth + 16,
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

  void _select(_Period tabPeriod) {
    if (tabPeriod == period) return;
    HapticFeedback.selectionClick();
    onChanged(tabPeriod);
  }
}

class _PeriodTab extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _PeriodTab({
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

String _monthLabel(Match m) {
  final date = m.playedAt.toLocal();
  return '${_shortMonths[date.month - 1]} ${date.year}';
}

class _Comparison extends StatelessWidget {
  const _Comparison({required this.matches});
  final List<Match> matches;
  @override
  Widget build(BuildContext context) => TextButton.icon(
    icon: const Icon(Icons.compare_arrows),
    label: const Text('Bandingkan dua laga'),
    onPressed: () {
      var first = matches.first, second = matches[1];
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        builder: (context) => StatefulBuilder(
          builder: (context, update) {
            Widget picker(
              Match selected,
              Match other,
              ValueChanged<Match> change,
            ) => DropdownButton<Match>(
              value: selected,
              isExpanded: true,
              items: [
                for (final m in matches)
                  if (m.id != other.id)
                    DropdownMenuItem(
                      value: m,
                      child: Text(
                        '${fmtDate(m.playedAt)} · ${m.title}',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
              ],
              onChanged: (m) {
                if (m != null) update(() => change(m));
              },
            );
            return SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    picker(first, second, (m) => first = m),
                    picker(second, first, (m) => second = m),
                    for (final (label, a, b) in [
                      (
                        'Jarak',
                        fmtKm(first.totalDistanceM),
                        fmtKm(second.totalDistanceM),
                      ),
                      (
                        'Top Speed',
                        fmtSpeedKmh(first.topSpeedKmh),
                        fmtSpeedKmh(second.topSpeedKmh),
                      ),
                      (
                        'Sprint',
                        '${first.sprintCount}',
                        '${second.sprintCount}',
                      ),
                      (
                        'Work Rate',
                        fmtMpm(first.workRateMpm),
                        fmtMpm(second.workRateMpm),
                      ),
                      ('HR', '${first.avgHr ?? '—'}', '${second.avgHr ?? '—'}'),
                    ])
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Row(
                          children: [
                            Expanded(child: Text(a)),
                            Expanded(
                              child: Text(label, textAlign: TextAlign.center),
                            ),
                            Expanded(child: Text(b, textAlign: TextAlign.end)),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      );
    },
  );
}
