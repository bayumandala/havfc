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
    return HavCard(
      padding: const EdgeInsets.all(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 50,
              decoration: BoxDecoration(
                color: HavColors.sage.withValues(alpha: 0.22),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('${local.day}',
                      style: theme.textTheme.titleMedium
                          ?.copyWith(fontFamily: 'Plus Jakarta Sans')),
                  Text(fmtShortDate(local).split(' ')[1],
                      style: theme.textTheme.labelSmall),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(match.title,
                      style: theme.textTheme.titleMedium,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 2),
                  Text(
                    [
                      if (match.scoreFor != 0 || match.scoreAgainst != 0)
                        '${match.scoreFor}–${match.scoreAgainst}',
                      if (match.position.isNotEmpty) match.position,
                      if (match.rating != null) '★ ${match.rating!.toStringAsFixed(1)}',
                      ?venueName,
                    ].join(' • '),
                    style: theme.textTheme.bodySmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 10,
                    children: [
                      _chip(theme, Icons.route, fmtKm(match.totalDistanceM)),
                      _chip(theme, Icons.speed, fmtSpeedKmh(match.topSpeedKmh)),
                      _chip(theme, Icons.timer_outlined, fmtMpm(match.workRateMpm)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            const Icon(Icons.chevron_right, color: HavColors.inkSecondary),
          ],
        ),
      ),
    );
  }

  Widget _chip(ThemeData theme, IconData icon, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: HavColors.inkSecondary),
        const SizedBox(width: 3),
        Text(label, style: theme.textTheme.labelSmall),
      ],
    );
  }
}
