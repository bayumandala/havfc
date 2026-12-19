import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/defaults.dart';
import '../../core/constants/palette.dart';
import '../../core/theme/widgets.dart';
import '../../data/local/database.dart';
import '../../providers.dart';
import 'venue_edit_screen.dart';

class VenuesScreen extends ConsumerWidget {
  const VenuesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final venuesAsync = ref.watch(venuesProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Venues')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const VenueEditScreen()),
        ),
        heroTag: null,
        backgroundColor: HavColors.ink,
        foregroundColor: HavColors.background,
        icon: const Icon(Icons.add_location_alt_outlined),
        label: const Text('Tambah Venue'),
      ),
      body: venuesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Gagal memuat venue: $e')),
        data: (venues) {
          if (venues.isEmpty) {
            return const EmptyState(
              icon: Icons.stadium_outlined,
              title: 'Belum ada venue',
              message:
                  'Simpan lapangan dengan 4 titik sudut GPS sekali, lalu auto-detection akan memakainya untuk setiap match di lapangan tersebut (< ${Defaults.autoVenueRadiusM} m).',
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
            itemCount: venues.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, i) => _VenueTile(venue: venues[i]),
          );
        },
      ),
    );
  }
}

class _VenueTile extends ConsumerWidget {
  final Venue venue;

  const _VenueTile({required this.venue});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final format = pitchFormatFromCode(venue.format);
    return HavCard(
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => VenueEditScreen(venue: venue)),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: HavColors.sage.withValues(alpha: 0.22),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.stadium, color: HavColors.ink),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(venue.name, style: theme.textTheme.titleMedium),
                  const SizedBox(height: 2),
                  Text(
                    '${format.label} • ${venue.lengthM.round()}×${venue.widthM.round()} m',
                    style: theme.textTheme.bodySmall,
                  ),
                  Text(
                    '${venue.centerLat.toStringAsFixed(5)}, ${venue.centerLon.toStringAsFixed(5)}',
                    style: theme.textTheme.labelSmall,
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Hapus venue',
              icon: const Icon(Icons.delete_outline),
              onPressed: () async {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Hapus venue?'),
                    content: Text('"${venue.name}" akan dihapus.'),
                    actions: [
                      TextButton(
                          onPressed: () => Navigator.pop(ctx, false),
                          child: const Text('Batal')),
                      FilledButton(
                          onPressed: () => Navigator.pop(ctx, true),
                          child: const Text('Hapus')),
                    ],
                  ),
                );
                if (ok == true) {
                  await ref.read(repositoryProvider).deleteVenue(venue.id);
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}
