import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../core/constants/palette.dart';
import '../../core/theme/widgets.dart';

class HomeOnboardingGuideCard extends StatelessWidget {
  const HomeOnboardingGuideCard({super.key});

  @override
  Widget build(BuildContext context) {
    return HavCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: const Column(
        children: [
          _GuideStep(
            step: '01',
            icon: Icons.watch_rounded,
            title: 'Ambil file .FIT atau .GPX',
            subtitle: 'Ekspor sesi sepak bola dari Garmin atau jam GPS lain.',
          ),
          _DottedConnector(),
          _GuideStep(
            step: '02',
            icon: Icons.stadium_rounded,
            title: 'Kalibrasi lapangan sekali',
            subtitle: 'Tandai 4 sudut venue agar otomatis terdeteksi di laga berikutnya.',
          ),
          _DottedConnector(),
          _GuideStep(
            step: '03',
            icon: Icons.insights_rounded,
            title: 'Analisis heatmap & work rate',
            subtitle: 'Seluruh proses berjalan lokal dan siap dipakai offline.',
          ),
        ],
      ),
    );
  }
}

/// Vertical dotted trail linking onboarding steps.
class _DottedConnector extends StatelessWidget {
  const _DottedConnector();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 34),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Column(
          children: [
            for (var i = 0; i < 3; i++)
              Container(
                width: 3,
                height: 3,
                margin: const EdgeInsets.only(bottom: 3),
                decoration: BoxDecoration(
                  color: HavColors.sage.withValues(alpha: 0.55),
                  shape: BoxShape.circle,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _GuideStep extends StatelessWidget {
  final String step;
  final IconData icon;
  final String title;
  final String subtitle;

  const _GuideStep({
    required this.step,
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
          Stack(
            clipBehavior: Clip.none,
            children: [
              HavIconBadge(icon: icon, size: 38, iconSize: 19, radius: 12),
              Positioned(
                right: -6,
                top: -6,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    color: HavColors.ink,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: HavColors.sage, width: 1),
                  ),
                  child: Text(
                    step,
                    style: const TextStyle(
                      fontFamily: 'Plus Jakarta Sans',
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                      color: HavColors.sage,
                      fontFeatures: [ui.FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ),
            ],
          ),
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
