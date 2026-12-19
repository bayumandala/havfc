import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/defaults.dart';
import '../../core/constants/palette.dart';
import '../../core/theme/widgets.dart';
import '../../core/utils/format.dart';
import '../../providers.dart';
import '../import_match/import_match_screen.dart';
import '../match_detail/match_detail_screen.dart';
import 'match_tile.dart';

class MatchesScreen extends ConsumerStatefulWidget {
  const MatchesScreen({super.key});

  @override
  ConsumerState<MatchesScreen> createState() => _MatchesScreenState();
}

class _MatchesScreenState extends ConsumerState<MatchesScreen> {
  String _format = 'all';
  String _position = 'all';

  void _openImport(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const ImportMatchScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final matchesAsync = ref.watch(matchesProvider);
    final venues = ref.watch(venuesProvider).value ?? const [];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Matches'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: HavActionPill(
              icon: Icons.add_rounded,
              label: 'Import .FIT',
              tooltip: 'Import match',
              onTap: () => _openImport(context),
            ),
          ),
        ],
      ),
      body: HavPageBody(
        child: matchesAsync.when(
          loading: () => const Center(
            child: CircularProgressIndicator(color: HavColors.ink),
          ),
          error: (e, _) => HavErrorState(
            title: 'Gagal memuat daftar match.',
            detail: '$e',
            onRetry: () => ref.invalidate(matchesProvider),
          ),
          data: (matches) {
            final venueById = {for (final v in venues) v.id: v};
            final positions = {
              for (final m in matches)
                if (m.position.trim().isNotEmpty) m.position.trim(),
            }.toList()..sort();

            final filtered = matches.where((m) {
              if (_format != 'all') {
                final v = m.venueId == null ? null : venueById[m.venueId];
                if (v == null || v.format != _format) return false;
              }
              if (_position != 'all' && m.position.trim() != _position) {
                return false;
              }
              return true;
            }).toList();

            final totalDist = filtered.fold<double>(
              0,
              (a, m) => a + m.totalDistanceM,
            );
            final peakSpeed = filtered.fold<double>(
              0,
              (a, m) => m.topSpeedKmh > a ? m.topSpeedKmh : a,
            );
            final avgWr = filtered.isEmpty
                ? 0.0
                : filtered.fold<double>(0, (a, m) => a + m.workRateMpm) /
                      filtered.length;
            final isFiltered = _format != 'all' || _position != 'all';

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
                                  isFiltered
                                      ? 'Ringkasan Filter'
                                      : 'Arsip Pertandingan',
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
                                label: '${filtered.length} Match',
                              ),
                            ],
                          ),
                          const SizedBox(height: 5),
                          Text(
                            matches.isEmpty
                                ? 'Semua sesi sepak bola yang kamu impor akan tercatat rapi di sini.'
                                : isFiltered
                                ? 'Menampilkan ${filtered.length} dari ${matches.length} pertandingan.'
                                : 'Saring berdasarkan format lapangan atau posisi bermain.',
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 13,
                              color: HavColors.background.withValues(
                                alpha: 0.78,
                              ),
                            ),
                          ),
                          if (filtered.isNotEmpty) ...[
                            const SizedBox(height: 16),
                            const HavHeroDivider(),
                            const SizedBox(height: 12),
                            HavHeroStatRow(
                              stats: [
                                HavHeroStat(
                                  label: 'Total Jarak',
                                  value:
                                      '${(totalDist / 1000).toStringAsFixed(1)} km',
                                ),
                                HavHeroStat(
                                  label: 'Peak Speed',
                                  value: fmtSpeedKmh(peakSpeed),
                                ),
                                HavHeroStat(
                                  label: 'Avg Work Rate',
                                  value: fmtMpm(avgWr),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  if (matches.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    StaggerItem(
                      index: 1,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Format Lapangan',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              if (isFiltered)
                                InkWell(
                                  onTap: () => setState(() {
                                    _format = 'all';
                                    _position = 'all';
                                  }),
                                  borderRadius: BorderRadius.circular(999),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2,
                                    ),
                                    child: Text(
                                      'Reset',
                                      style: theme.textTheme.labelSmall
                                          ?.copyWith(
                                            color: HavColors.positiveInk,
                                            fontWeight: FontWeight.w600,
                                          ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          _FilterStrip(
                            options: [
                              (value: 'all', label: 'Semua'),
                              for (final f in PitchFormat.values)
                                (value: f.code, label: f.label),
                            ],
                            selected: _format,
                            onSelected: (v) => setState(() => _format = v),
                          ),
                          if (positions.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            Text(
                              'Posisi',
                              style: theme.textTheme.labelSmall?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 8),
                            _FilterStrip(
                              options: [
                                (value: 'all', label: 'Semua posisi'),
                                for (final p in positions) (value: p, label: p),
                              ],
                              selected: _position,
                              onSelected: (v) => setState(() => _position = v),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 22),
                  if (filtered.isEmpty)
                    StaggerItem(
                      index: 2,
                      child: HavCard(
                        padding: EdgeInsets.zero,
                        child: EmptyState(
                          icon: matches.isEmpty
                              ? Icons.sports_soccer_rounded
                              : Icons.filter_alt_outlined,
                          title: matches.isEmpty
                              ? 'Belum ada pertandingan'
                              : 'Tidak ada match yang cocok',
                          message: matches.isEmpty
                              ? 'Tekan tombol Import .FIT di kanan atas untuk menambahkan pertandingan pertamamu.'
                              : 'Coba ubah atau reset filter format lapangan dan posisi.',
                          action: matches.isEmpty
                              ? null
                              : OutlinedButton(
                                  onPressed: () => setState(() {
                                    _format = 'all';
                                    _position = 'all';
                                  }),
                                  child: const Text('Reset Filter'),
                                ),
                        ),
                      ),
                    )
                  else ...[
                    StaggerItem(
                      index: 2,
                      child: SectionHeader(
                        'Daftar Pertandingan',
                        trailing: HavCountPill('${filtered.length} laga'),
                      ),
                    ),
                    for (var i = 0; i < filtered.length; i++) ...[
                      StaggerItem(
                        index: 3 + i,
                        child: MatchTile(
                          match: filtered[i],
                          venueName: filtered[i].venueId == null
                              ? null
                              : venueById[filtered[i].venueId]?.name,
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) =>
                                  MatchDetailScreen(matchId: filtered[i].id),
                            ),
                          ),
                        ),
                      ),
                      if (i != filtered.length - 1) const SizedBox(height: 12),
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

class _FilterStrip extends StatelessWidget {
  final List<({String value, String label})> options;
  final String selected;
  final ValueChanged<String> onSelected;

  const _FilterStrip({
    required this.options,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (var i = 0; i < options.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            _FilterPill(
              label: options[i].label,
              selected: options[i].value == selected,
              onTap: () => onSelected(options[i].value),
            ),
          ],
        ],
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      button: true,
      selected: selected,
      child: BouncyTap(
        pressedScale: 0.95,
        child: Material(
          color: selected ? HavColors.ink : HavColors.surface,
          shape: StadiumBorder(
            side: BorderSide(
              color: selected ? HavColors.ink : HavColors.border,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 40, minWidth: 44),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 15),
                child: Center(
                  widthFactor: 1,
                  child: Text(
                    label,
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontSize: 12,
                      color: selected
                          ? HavColors.background
                          : HavColors.inkSecondary,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
