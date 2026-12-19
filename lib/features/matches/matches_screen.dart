import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/defaults.dart';
import '../../core/constants/palette.dart';
import '../../core/theme/widgets.dart';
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final matchesAsync = ref.watch(matchesProvider);
    final venues = ref.watch(venuesProvider).value ?? const [];

    return Scaffold(
      appBar: AppBar(title: const Text('Matches')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => Navigator.of(context)
            .push(MaterialPageRoute(builder: (_) => const ImportMatchScreen())),
        heroTag: null,
        tooltip: 'Import match',
        child: const Icon(Icons.add),
      ),
      body: HavPageBody(
        child: matchesAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text('Gagal memuat data: $e')),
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

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 4, bottom: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Text(
                          'Format Lapangan',
                          style: theme.textTheme.labelSmall,
                        ),
                      ),
                      const SizedBox(height: 6),
                      _FilterStrip(
                        options: [
                          (value: 'all', label: 'Semua'),
                          for (final f in PitchFormat.values)
                            (value: f.code, label: f.label),
                        ],
                        selected: _format,
                        onSelected: (v) => setState(() => _format = v),
                      ),
                      const SizedBox(height: 10),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Text(
                          'Posisi',
                          style: theme.textTheme.labelSmall,
                        ),
                      ),
                      const SizedBox(height: 6),
                      _FilterStrip(
                        options: [
                          (value: 'all', label: 'Semua posisi'),
                          for (final p in positions) (value: p, label: p),
                        ],
                        selected: _position,
                        onSelected: (v) => setState(() => _position = v),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: filtered.isEmpty
                      ? const EmptyState(
                          icon: Icons.filter_alt_outlined,
                          title: 'Tidak ada match',
                          message: 'Belum ada pertandingan yang cocok dengan filter, atau impor file .FIT terlebih dahulu.',
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                          itemCount: filtered.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 12),
                          itemBuilder: (context, i) {
                            final m = filtered[i];
                            return MatchTile(
                              match: m,
                              venueName: m.venueId == null
                                  ? null
                                  : venueById[m.venueId]?.name,
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) =>
                                      MatchDetailScreen(matchId: m.id),
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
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
      padding: const EdgeInsets.symmetric(horizontal: 16),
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
      child: Material(
        color: selected ? HavColors.ink : HavColors.surface,
        shape: StadiumBorder(
          side: BorderSide(
            color: selected ? HavColors.ink : HavColors.borderStrong,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    label,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: selected
                          ? HavColors.background
                          : HavColors.inkSecondary,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
