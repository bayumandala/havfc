import 'package:material_ui/material_ui.dart';

import '../../core/constants/palette.dart';
import '../../core/theme/widgets.dart';
import '../../core/utils/format.dart';
import 'home_summary_section.dart';

class HomeHeroBanner extends StatelessWidget {
  final HomeSummaryStats allStats;
  final String greeting;
  final VoidCallback onImport;

  const HomeHeroBanner({
    super.key,
    required this.allStats,
    required this.greeting,
    required this.onImport,
  });

  @override
  Widget build(BuildContext context) {
    final hasMatches = allStats.count > 0;
    final hasContrib = allStats.totalGoals > 0 || allStats.totalAssists > 0;

    return HavHeroCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  greeting,
                  style: const TextStyle(
                    fontFamily: 'Plus Jakarta Sans',
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: HavColors.background,
                    letterSpacing: -0.5,
                    height: 1.15,
                  ),
                ),
              ),
              if (hasMatches) ...[
                const SizedBox(width: 12),
                HavHeroPill(
                  icon: allStats.avgRating != null
                      ? Icons.star_rounded
                      : Icons.sports_soccer_rounded,
                  label: allStats.avgRating != null
                      ? allStats.avgRating!.toStringAsFixed(1)
                      : '${allStats.count} laga',
                ),
              ],
            ],
          ),
          const SizedBox(height: 6),
          Text(
            hasMatches
                ? 'Total jarak · ${allStats.count} laga sepanjang waktu'
                : 'Impor file .FIT atau .GPX dari jam tangan untuk mulai menganalisis performa bermain.',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 13,
              color: HavColors.background.withValues(alpha: 0.78),
              height: 1.4,
            ),
          ),
          if (hasMatches) ...[
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: (allStats.totalDistanceM / 1000).toStringAsFixed(2),
                    style: Theme.of(context).textTheme.headlineLarge
                        ?.copyWith(color: HavColors.background),
                  ),
                  TextSpan(
                    text: ' km',
                    style: Theme.of(context).textTheme.titleLarge
                        ?.copyWith(color: HavColors.sage),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            const HavHeroDivider(),
            const SizedBox(height: 14),
            HavHeroStatRow(
              stats: [
                HavHeroStat(label: 'Sprint', value: '${allStats.totalSprints}'),
                HavHeroStat(
                  label: 'Top Speed',
                  value: fmtSpeedKmh(allStats.peakSpeedKmh),
                ),
                HavHeroStat(
                  label: hasContrib ? 'Gol / Assist' : 'Durasi Main',
                  value: hasContrib
                      ? '${allStats.totalGoals}G • ${allStats.totalAssists}A'
                      : fmtDuration(allStats.totalDurationSec),
                ),
              ],
            ),
          ],
          ...[
            const SizedBox(height: 18),
            BouncyTap(
              child: Material(
                color: HavColors.sage,
                borderRadius: BorderRadius.circular(999),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: onImport,
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 18, vertical: 15),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.upload_file_rounded,
                          size: 18,
                          color: HavColors.ink,
                        ),
                        SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            'Impor pertandingan',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: 'Plus Jakarta Sans',
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: HavColors.ink,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
