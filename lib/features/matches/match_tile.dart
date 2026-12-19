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
    final hasScore = match.scoreFor > 0 || match.scoreAgainst > 0;
    var resultBg = HavColors.sage.withValues(alpha: 0.2);
    var resultText = HavColors.ink;
    var resultTitle = 'MATCH';

    if (hasScore) {
      if (match.scoreFor > match.scoreAgainst) {
        resultBg = const Color(0xFFD1E7DD);
        resultText = const Color(0xFF0F5132);
        resultTitle = 'MENANG';
      } else if (match.scoreFor < match.scoreAgainst) {
        resultBg = const Color(0xFFF8D7DA);
        resultText = const Color(0xFF842029);
        resultTitle = 'KALAH';
      } else {
        resultBg = const Color(0xFFFFF3CD);
        resultText = const Color(0xFF664D03);
        resultTitle = 'SERI';
      }
    }

    return BouncyTap(
      pressedScale: 0.97,
      child: HavCard(
        padding: EdgeInsets.zero,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: resultBg,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        resultTitle,
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: resultText,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        match.title.isEmpty ? 'Pertandingan' : match.title,
                        style: theme.textTheme.titleMedium,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 14,
                      color: HavColors.inkSecondary,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(
                      Icons.calendar_today_rounded,
                      size: 13,
                      color: HavColors.inkSecondary,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      fmtDate(match.playedAt),
                      style: theme.textTheme.bodySmall,
                    ),
                    if (venueName != null) ...[
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          '•  $venueName',
                          style: theme.textTheme.bodySmall,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ],
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Divider(height: 1),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    Expanded(
                      child: _miniStat(
                        theme,
                        label: 'Jarak',
                        value: fmtKm(match.totalDistanceM),
                        icon: Icons.directions_run_rounded,
                      ),
                    ),
                    Expanded(
                      child: _miniStat(
                        theme,
                        label: 'Top Speed',
                        value: fmtSpeedKmh(match.topSpeedKmh),
                        icon: Icons.speed_rounded,
                      ),
                    ),
                    Expanded(
                      child: _miniStat(
                        theme,
                        label: 'Sprint',
                        value: '${match.sprintCount}x',
                        icon: Icons.bolt_rounded,
                      ),
                    ),
                    Expanded(
                      child: _miniStat(
                        theme,
                        label: 'Work Rate',
                        value: fmtMpm(match.workRateMpm),
                        icon: Icons.timer_outlined,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _miniStat(
    ThemeData theme, {
    required String label,
    required String value,
    required IconData icon,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 13, color: HavColors.sage),
                const SizedBox(width: 4),
                Text(label, style: theme.textTheme.labelSmall),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              value,
              style: const TextStyle(
                fontFamily: 'Plus Jakarta Sans',
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: HavColors.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
