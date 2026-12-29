import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/palette.dart';
import '../../core/theme/widgets.dart';
import '../../core/utils/format.dart';
import '../../data/local/database.dart';
import '../../providers.dart';
import '../match_detail/pitch_painters.dart';

class MatchTile extends StatelessWidget {
  final Match match;
  final String? venueName;
  final VoidCallback onTap;
  final bool compact;
  final bool featured;

  const MatchTile({
    super.key,
    required this.match,
    this.venueName,
    required this.onTap,
    this.compact = false,
    this.featured = false,
  });

  @override
  Widget build(BuildContext context) {
    final type = Theme.of(context).textTheme;
    final color = Theme.of(context).brightness == Brightness.dark
        ? HavColors.background
        : switch (match.result) {
            'Menang' => HavColors.positiveInk,
            'Kalah' => HavColors.heatPeak,
            _ => HavColors.inkSecondary,
          };
    final stats = [
      ('Jarak', fmtKm(match.totalDistanceM)),
      ('Top Speed', fmtSpeedKmh(match.topSpeedKmh)),
      ('Sprint', '${match.sprintCount}×'),
    ];
    return BouncyTap(
      child: HavCard(
        padding: EdgeInsets.zero,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        [fmtDate(match.playedAt), ?venueName].join(' · '),
                        style: type.bodySmall,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (match.hasScore)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.09),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          match.result.toUpperCase(),
                          style: type.labelSmall?.copyWith(
                            color: color,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        match.title.isEmpty ? 'Pertandingan' : match.title,
                        style: type.titleMedium,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(match.scoreLabel, style: type.headlineSmall),
                  ],
                ),
                if (compact)
                  Text(stats.first.$2, style: type.bodySmall)
                else ...[
                  const Divider(height: 24),
                  if (featured && venueName != null)
                    Consumer(
                      builder: (context, ref, child) {
                        final cache = ref.watch(thumbnailProvider(match));
                        if (cache.isLoading) {
                          return const LinearProgressIndicator();
                        }
                        final data = cache.value;
                        if (data == null ||
                            data.kde.isEmpty ||
                            !data.kde.any((v) => v > 0)) {
                          return const SizedBox.shrink();
                        }
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: Hero(
                            tag: 'pitch-${match.id}',
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: AspectRatio(
                                aspectRatio: defaultPitchAspectRatio,
                                child: CustomPaint(
                                  painter: PitchHeatmapPainter(
                                    grid: data.kde,
                                    cols: data.kdeCols,
                                    rows: data.kdeRows,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  Wrap(
                    spacing: 20,
                    runSpacing: 12,
                    children: [
                      for (final (label, value) in stats)
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(value, style: type.titleMedium),
                            Text(label, style: type.bodySmall),
                          ],
                        ),
                    ],
                  ),
                  if (featured)
                    const Padding(
                      padding: EdgeInsets.only(top: 16),
                      child: Row(
                        children: [
                          Expanded(child: Text('Lihat analisis lengkap')),
                          Icon(Icons.arrow_forward_rounded),
                        ],
                      ),
                    ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
