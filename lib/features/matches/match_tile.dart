import 'package:material_ui/material_ui.dart';

import '../../core/constants/palette.dart';
import '../../core/theme/widgets.dart';
import '../../core/utils/format.dart';
import '../../data/local/database.dart';

class MatchTile extends StatelessWidget {
  final Match match;
  final String? venueName;
  final VoidCallback onTap;

  const MatchTile({
    super.key,
    required this.match,
    this.venueName,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final local = match.playedAt.toLocal();
    final meta = [
      if (match.scoreFor != 0 || match.scoreAgainst != 0)
        '${match.scoreFor}–${match.scoreAgainst}',
      if (match.position.isNotEmpty) match.position,
      ?venueName,
    ].join(' • ');

    return HavCard(
      padding: EdgeInsets.zero,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 52,
                decoration: BoxDecoration(
                  color: HavColors.sage.withValues(alpha: 0.24),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '${local.day}',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontFamily: 'Plus Jakarta Sans',
                        height: 1,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      fmtShortDate(local).split(' ')[1].toUpperCase(),
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            match.title,
                            style: theme.textTheme.titleMedium,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (match.rating != null) ...[
                          const SizedBox(width: 8),
                          _ratingPill(theme, match.rating!),
                        ],
                      ],
                    ),
                    if (meta.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        meta,
                        style: theme.textTheme.bodySmall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        _metricChip(
                          theme,
                          Icons.route,
                          fmtKm(match.totalDistanceM),
                        ),
                        _metricChip(
                          theme,
                          Icons.speed,
                          fmtSpeedKmh(match.topSpeedKmh),
                        ),
                        _metricChip(
                          theme,
                          Icons.timer_outlined,
                          fmtMpm(match.workRateMpm),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              const Icon(Icons.chevron_right, color: HavColors.inkSecondary),
            ],
          ),
        ),
      ),
    );
  }

  Widget _ratingPill(ThemeData theme, double rating) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: HavColors.sage.withValues(alpha: 0.24),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.star_rounded, size: 13, color: HavColors.ink),
          const SizedBox(width: 2),
          Text(
            rating.toStringAsFixed(1),
            style: theme.textTheme.labelSmall?.copyWith(
              color: HavColors.ink,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _metricChip(ThemeData theme, IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: HavColors.background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: HavColors.inkSecondary),
          const SizedBox(width: 4),
          Text(label, style: theme.textTheme.labelSmall),
        ],
      ),
    );
  }
}
