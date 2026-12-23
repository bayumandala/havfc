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
                      : '${allStats.count} Match',
                ),
              ],
            ],
          ),
          const SizedBox(height: 6),
          Text(
            hasMatches
                ? 'Performa terakumulasi dari ${allStats.count} pertandingan tercatat.'
                : 'Import file .FIT atau .GPX dari jam tangan untuk mulai menganalisis performa bermain.',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 13,
              color: HavColors.background.withValues(alpha: 0.78),
              height: 1.4,
            ),
          ),
          if (hasMatches) ...[
            const SizedBox(height: 18),
            const HavHeroDivider(),
            const SizedBox(height: 14),
            HavHeroStatRow(
              stats: [
                HavHeroStat(
                  label: 'Total Jarak',
                  value:
                      '${(allStats.totalDistanceM / 1000).toStringAsFixed(1)} km',
                ),
                HavHeroStat(
                  label: 'Peak Speed',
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
          ] else ...[
            const SizedBox(height: 18),
            BouncyTap(
              child: Material(
                color: HavColors.sage,
                borderRadius: BorderRadius.circular(999),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: onImport,
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.upload_file_rounded,
                          size: 18,
                          color: HavColors.ink,
                        ),
                        SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            'Import File .FIT / .GPX',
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
