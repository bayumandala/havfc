import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/defaults.dart';
import '../../core/constants/palette.dart';
import '../../core/theme/widgets.dart';
import '../../data/local/database.dart';
import '../../providers.dart';
import 'venue_edit_screen.dart';

class VenuesScreen extends ConsumerWidget {
  const VenuesScreen({super.key});

  void _openVenueEdit(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const VenueEditScreen()),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final venuesAsync = ref.watch(venuesProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Venues'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: HavActionPill(
              icon: Icons.add_location_alt_rounded,
              label: 'Tambah Venue',
              onTap: () => _openVenueEdit(context),
            ),
          ),
        ],
      ),
      body: HavPageBody(
        child: venuesAsync.when(
          loading: () => const Center(
            child: CircularProgressIndicator(color: HavColors.ink),
          ),
          error: (e, _) => HavErrorState(
            title: 'Gagal memuat daftar venue.',
            detail: '$e',
            onRetry: () => ref.invalidate(venuesProvider),
          ),
          data: (venues) {
            final count11 = venues.where((v) => v.format == '11v11').length;
            final countMini = venues
                .where((v) => v.format == 'mini_soccer')
                .length;
            final countFutsal = venues.where((v) => v.format == 'futsal').length;

            return RefreshIndicator(
              color: HavColors.ink,
              onRefresh: () async => ref.invalidate(venuesProvider),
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
                              const Expanded(
                                child: Text(
                                  'Library Lapangan',
                                  style: TextStyle(
                                    fontFamily: 'Plus Jakarta Sans',
                                    fontSize: 22,
                                    fontWeight: FontWeight.w700,
                                    color: HavColors.background,
                                    letterSpacing: -0.4,
                                  ),
                                ),
                              ),
                              HavHeroPill(
                                icon: Icons.stadium_rounded,
                                label: '${venues.length} Venue',
                              ),
                            ],
                          ),
                          const SizedBox(height: 5),
                          Text(
                            venues.isEmpty
                                ? 'Kalibrasi 4 sudut lapangan sekali. Auto-detect aktif dalam radius ${Defaults.autoVenueRadiusM.round()} m.'
                                : 'Venue terdeteksi otomatis setiap kali titik tengah GPS match berada < ${Defaults.autoVenueRadiusM.round()} m.',
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 13,
                              color: HavColors.background.withValues(
                                alpha: 0.78,
                              ),
                              height: 1.4,
                            ),
                          ),
                          if (venues.isNotEmpty) ...[
                            const SizedBox(height: 16),
                            const HavHeroDivider(),
                            const SizedBox(height: 12),
                            HavHeroStatRow(
                              stats: [
                                HavHeroStat(
                                  label: '11v11',
                                  value: '$count11',
                                ),
                                HavHeroStat(
                                  label: 'Mini Soccer',
                                  value: '$countMini',
                                ),
                                HavHeroStat(
                                  label: 'Futsal',
                                  value: '$countFutsal',
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  if (venues.isEmpty) ...[
                    const StaggerItem(
                      index: 1,
                      child: SectionHeader('Cara Kerja'),
                    ),
                    StaggerItem(
                      index: 2,
                      child: HavCard(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        child: const Column(
                          children: [
                            _VenueGuideStep(
                              icon: Icons.pin_drop_rounded,
                              title: 'Tandai 4 sudut GPS',
                              subtitle:
                                  'Simpan koordinat TL, TR, BR, dan BL satu kali.',
                            ),
                            Divider(height: 1),
                            _VenueGuideStep(
                              icon: Icons.my_location_rounded,
                              title: 'Auto-detection otomatis',
                              subtitle:
                                  'Match baru langsung diproyeksikan ke lapangan yang cocok.',
                            ),
                          ],
                        ),
                      ),
                    ),
                  ] else ...[
                    StaggerItem(
                      index: 1,
                      child: SectionHeader(
                        'Lapangan Tersimpan',
                        trailing: HavCountPill('${venues.length} venue'),
                      ),
                    ),
                    for (var i = 0; i < venues.length; i++) ...[
                      StaggerItem(
                        index: 2 + i,
                        child: _VenueTile(venue: venues[i]),
                      ),
                      if (i != venues.length - 1) const SizedBox(height: 12),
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

class _VenueGuideStep extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _VenueGuideStep({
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
          HavIconBadge(icon: icon, size: 38, iconSize: 19, radius: 12),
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

class _VenueTile extends ConsumerWidget {
  final Venue venue;

  const _VenueTile({required this.venue});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final format = pitchFormatFromCode(venue.format);
    return BouncyTap(
      pressedScale: 0.98,
      child: HavCard(
        padding: EdgeInsets.zero,
        child: InkWell(
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => VenueEditScreen(venue: venue)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                const HavIconBadge(
                  icon: Icons.stadium_rounded,
                  size: 48,
                  iconSize: 22,
                  radius: 14,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        venue.name,
                        style: theme.textTheme.titleMedium,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: HavColors.sage.withValues(alpha: 0.22),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              format.label,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: HavColors.positiveInk,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: HavColors.background,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '${venue.lengthM.round()}×${venue.widthM.round()} m',
                              style: theme.textTheme.labelSmall?.copyWith(
                                fontFeatures: const [
                                  ui.FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Row(
                        children: [
                          const Icon(
                            Icons.location_on_outlined,
                            size: 12,
                            color: HavColors.inkSecondary,
                          ),
                          const SizedBox(width: 3),
                          Flexible(
                            child: Text(
                              '${venue.centerLat.toStringAsFixed(5)}, ${venue.centerLon.toStringAsFixed(5)}',
                              style: theme.textTheme.labelSmall?.copyWith(
                                fontFeatures: const [
                                  ui.FontFeature.tabularFigures(),
                                ],
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Hapus venue',
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    color: HavColors.inkSecondary,
                    size: 20,
                  ),
                  onPressed: () async {
                    final ok = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('Hapus venue?'),
                        content: Text('"${venue.name}" akan dihapus.'),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(ctx, false),
                            child: const Text('Batal'),
                          ),
                          FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: HavColors.heatPeak,
                              foregroundColor: HavColors.surface,
                            ),
                            onPressed: () => Navigator.pop(ctx, true),
                            child: const Text('Hapus'),
                          ),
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
        ),
      ),
    );
  }
}
