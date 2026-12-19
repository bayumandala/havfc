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
    final matchesAsync = ref.watch(matchesProvider);
    final venues = ref.watch(venuesProvider).value ?? const [];

    return Scaffold(
      appBar: AppBar(title: const Text('Matches')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const ImportMatchScreen()),
        ),
        heroTag: null,
        backgroundColor: HavColors.ink,
        foregroundColor: HavColors.background,
        child: const Icon(Icons.add),
      ),
      body: matchesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Gagal memuat data: $e')),
        data: (matches) {
          final venueById = {for (final v in venues) v.id: v};
          final positions = {
            for (final m in matches)
              if (m.position.trim().isNotEmpty) m.position.trim(),
          }.toList()
            ..sort();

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
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _format,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Format Lapangan',
                          contentPadding: EdgeInsets.symmetric(
                              horizontal: 12, vertical: 8),
                        ),
                        items: [
                          const DropdownMenuItem(
                              value: 'all', child: Text('Semua format')),
                          for (final f in PitchFormat.values)
                            DropdownMenuItem(
                                value: f.code, child: Text(f.label)),
                        ],
                        onChanged: (v) => setState(() => _format = v ?? 'all'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _position,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Posisi',
                          contentPadding: EdgeInsets.symmetric(
                              horizontal: 12, vertical: 8),
                        ),
                        items: [
                          const DropdownMenuItem(
                              value: 'all', child: Text('Semua posisi')),
                          for (final p in positions)
                            DropdownMenuItem(value: p, child: Text(p)),
                        ],
                        onChanged: (v) =>
                            setState(() => _position = v ?? 'all'),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: filtered.isEmpty
                    ? const EmptyState(
                        icon: Icons.filter_alt_outlined,
                        title: 'Tidak ada match',
                        message:
                            'Belum ada pertandingan yang cocok dengan filter, atau impor file .FIT terlebih dahulu.',
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                        itemCount: filtered.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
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
    );
  }
}
