import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../core/constants/defaults.dart';
import '../../core/constants/palette.dart';
import '../../core/theme/widgets.dart';
import '../../core/utils/format.dart';
import '../../data/local/database.dart';
import '../../providers.dart';
import '../../domain/models/match_metrics.dart';

const _speedZoneColors = [
  HavColors.inkSecondary,
  HavColors.sage,
  HavColors.heatMid,
  HavColors.heatHigh,
  HavColors.heatPeak,
];

const _hrZoneColors = [
  HavColors.inkSecondary,
  HavColors.sage,
  HavColors.heatMid,
  HavColors.heatHigh,
  HavColors.heatPeak,
];

class MatchOverviewTab extends StatelessWidget {
  final Widget? pitchPreview;
  final Match match;
  final MatchMetrics? metrics;
  final String? venueName;
  final VoidCallback onEditSplit;

  const MatchOverviewTab({
    super.key,
    this.pitchPreview,
    required this.match,
    required this.metrics,
    required this.venueName,
    required this.onEditSplit,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final m = metrics;
    if (m == null) {
      return const EmptyState(
        icon: Icons.analytics_outlined,
        title: 'Metrics belum tersedia',
        message: 'Data metrik match ini tidak dapat dibaca.',
      );
    }

    final hrTotal = m.hrZoneTimeSec.values.fold<double>(0, (a, b) => a + b);
    final hasScore = match.hasScore;
    final resultLabel = match.result.toUpperCase();
    final metaParts = [
      fmtDate(match.playedAt),
      if (match.position.isNotEmpty) match.position,
      ?venueName,
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        StaggerItem(
          index: 0,
          child: HavHeroCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: HavColors.sage.withValues(alpha: 0.24),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        resultLabel,
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.4,
                          color: HavColors.sage,
                        ),
                      ),
                    ),
                    const Spacer(),
                    if (match.rating != null)
                      HavHeroPill(
                        icon: Icons.star_rounded,
                        label: '${match.rating!.toStringAsFixed(1)}/10',
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Center(
                  child: Column(
                    children: [
                      if (hasScore)
                        Text(
                          match.scoreLabel,
                          style: theme.textTheme.headlineLarge?.copyWith(
                            color: HavColors.background,
                          ),
                        ),
                      Text(
                        metaParts.join(' · '),
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: HavColors.background,
                        ),
                      ),
                      if (match.goals > 0 || match.assists > 0)
                        Text(
                          '${match.goals} gol · ${match.assists} assist',
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: HavColors.sage,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                const HavHeroDivider(),
                const SizedBox(height: 12),
                HavHeroStatRow(
                  stats: [
                    HavHeroStat(
                      label: 'Total Jarak',
                      value: fmtKm(m.totalDistanceM),
                    ),
                    HavHeroStat(
                      label: 'Top Speed',
                      value: fmtSpeedKmh(m.topSpeedKmh),
                    ),
                    HavHeroStat(
                      label: 'Work Rate',
                      value: fmtMpm(m.workRateMpm),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        ?pitchPreview,
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            icon: const Icon(Icons.info_outline),
            label: const Text('Arti metrik'),
            onPressed: () => showModalBottomSheet<void>(
              context: context,
              useSafeArea: true,
              builder: (_) => const SafeArea(
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ListTile(
                        title: Text('Work Rate'),
                        subtitle: Text(
                          'Jarak dalam meter per menit bermain aktif.',
                        ),
                      ),
                      ListTile(
                        title: Text('HSR'),
                        subtitle: Text(
                          'Jarak lari kecepatan tinggi termasuk sprint.',
                        ),
                      ),
                      ListTile(
                        title: Text('HR'),
                        subtitle: Text(
                          'Detak jantung per menit. Zona mengikuti pengaturan HR maksimum di profil.',
                        ),
                      ),
                      ListTile(
                        title: Text('Sprint'),
                        subtitle: Text(
                          'Jumlah sprint berdasarkan ambang kecepatan di profil.',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        StaggerItem(
          index: 1,
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: HavCard(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Sprint',
                                style: TextStyle(
                                  fontFamily: 'Inter',
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                            HavIconBadge(
                              icon: Icons.bolt_rounded,
                              size: 28,
                              iconSize: 15,
                              radius: 9,
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        HavUnitNumber(
                          value: '${m.sprintCount}',
                          unit: 'kali',
                          fontSize: 22,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          fmtKm(m.sprintDistanceM),
                          style: theme.textTheme.bodySmall,
                        ),
                        const SizedBox(height: 8),
                        HavAnimatedBar(
                          value: m.totalDistanceM > 0
                              ? m.sprintDistanceM / m.totalDistanceM
                              : 0,
                          color: HavColors.heatMid,
                          height: 6,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: HavCard(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Durasi Aktif',
                                style: TextStyle(
                                  fontFamily: 'Inter',
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                            HavIconBadge(
                              icon: Icons.timer_rounded,
                              size: 28,
                              iconSize: 15,
                              radius: 9,
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            fmtDuration(m.activeDurationSec),
                            style: const TextStyle(
                              fontFamily: 'Plus Jakarta Sans',
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.4,
                              fontFeatures: [ui.FontFeature.tabularFigures()],
                            ),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Avg ${fmtSpeedKmh(m.avgSpeedKmh)}',
                          style: theme.textTheme.bodySmall,
                        ),
                        const SizedBox(height: 8),
                        HavAnimatedBar(
                          value: (m.activeDurationSec / 5400).clamp(0.0, 1.0),
                          color: HavColors.sage,
                          height: 6,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        StaggerItem(
          index: 2,
          child: HavStripCard(
            metrics: [
              HavStripMetric(
                icon: Icons.favorite_rounded,
                label: 'Avg HR',
                value: m.avgHr == null ? '-' : '${m.avgHr!.round()} bpm',
              ),
              HavStripMetric(
                icon: Icons.monitor_heart_rounded,
                label: 'Max HR',
                value: m.maxHr == null ? '-' : '${m.maxHr!.round()} bpm',
              ),
              HavStripMetric(
                icon: Icons.my_location_rounded,
                label: 'Avg Pos',
                value: m.avgX == null
                    ? '-'
                    : '${(m.avgX! * 100).round()}%, ${(m.avgY! * 100).round()}%',
              ),
            ],
          ),
        ),
        if (match.notes.trim().isNotEmpty) ...[
          const SizedBox(height: 22),
          const StaggerItem(index: 3, child: SectionHeader('Catatan')),
          StaggerItem(
            index: 4,
            child: HavCard(
              child: Text(
                match.notes.trim(),
                style: theme.textTheme.bodyMedium?.copyWith(height: 1.45),
              ),
            ),
          ),
        ],
        const SizedBox(height: 24),
        StaggerItem(
          index: 3,
          child: SectionHeader(
            'Perbandingan babak',
            trailing: TextButton.icon(
              onPressed: onEditSplit,
              icon: const Icon(Icons.tune_rounded, size: 16),
              label: const Text('Atur split'),
            ),
          ),
        ),
        StaggerItem(
          index: 4,
          child: HavCard(
            child: Column(
              children: [
                _halfRow(theme, '', 'Babak 1', 'Babak 2', header: true),
                const Divider(height: 12),
                _halfCompare(
                  theme,
                  'Jarak',
                  m.half1.distanceM,
                  m.half2.distanceM,
                ),
                _halfCompare(
                  theme,
                  'Work Rate',
                  m.half1.workRateMpm,
                  m.half2.workRateMpm,
                ),
                _halfCompare(
                  theme,
                  'HSR',
                  m.half1.hsrDistanceM,
                  m.half2.hsrDistanceM,
                ),
                _halfCompare(
                  theme,
                  'Sprint',
                  m.half1.sprintCount.toDouble(),
                  m.half2.sprintCount.toDouble(),
                ),
                _halfCompare(
                  theme,
                  'Top Speed',
                  m.half1.topSpeedKmh,
                  m.half2.topSpeedKmh,
                ),
                _halfCompare(
                  theme,
                  'Avg HR',
                  m.half1.avgHr ?? 0,
                  m.half2.avgHr ?? 0,
                  display: (v, isFirst) =>
                      (isFirst ? m.half1.avgHr : m.half2.avgHr) == null
                      ? '-'
                      : '${v.round()} bpm',
                ),
                const Divider(height: 20),
                if (m.half1.workRateMpm > 0 && m.half2.durationSec > 0)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(
                      'Work Rate ${m.half2.workRateMpm >= m.half1.workRateMpm ? 'naik' : 'turun'} ${((m.half2.workRateMpm / m.half1.workRateMpm - 1) * 100).abs().toStringAsFixed(1)}% pada babak kedua.',
                    ),
                  ),
                Row(
                  children: [
                    Expanded(
                      child: _dropChip(
                        theme,
                        'Perubahan Work Rate',
                        fmtPct(m.workRateDropPct),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _dropChip(
                        theme,
                        'Perubahan HSR',
                        fmtPct(m.hsrDropPct),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
        const StaggerItem(index: 5, child: SectionHeader('Zona Kecepatan')),
        StaggerItem(
          index: 6,
          child: HavCard(
            child: Column(
              children: [
                for (var i = 0; i < SpeedZones.keys.length; i++)
                  ZoneBar(
                    label: SpeedZones.labels[i],
                    value: m.totalDistanceM > 0
                        ? (m.speedZoneDistanceM[SpeedZones.keys[i]] ?? 0) /
                              m.totalDistanceM
                        : 0,
                    trailing:
                        '${fmtKm(m.speedZoneDistanceM[SpeedZones.keys[i]] ?? 0)} · ${fmtDuration(m.speedZoneTimeSec[SpeedZones.keys[i]] ?? 0)}',
                    color: _speedZoneColors[i],
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
        const StaggerItem(index: 7, child: SectionHeader('Zona Detak Jantung')),
        StaggerItem(
          index: 8,
          child: HavCard(
            child: hrTotal <= 0
                ? Row(
                    children: [
                      const HavIconBadge(
                        icon: Icons.heart_broken_outlined,
                        size: 36,
                        iconSize: 18,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Data heart rate tidak tersedia untuk pertandingan ini.',
                          style: theme.textTheme.bodySmall,
                        ),
                      ),
                    ],
                  )
                : Column(
                    children: [
                      for (var i = 0; i < HrZones.keys.length; i++)
                        ZoneBar(
                          label: HrZones.labels[i],
                          value:
                              (m.hrZoneTimeSec[HrZones.keys[i]] ?? 0) / hrTotal,
                          trailing: fmtDuration(
                            m.hrZoneTimeSec[HrZones.keys[i]] ?? 0,
                          ),
                          color: _hrZoneColors[i],
                        ),
                    ],
                  ),
          ),
        ),
      ],
    );
  }

  Widget _halfCompare(
    ThemeData theme,
    String label,
    double a,
    double b, {
    String Function(double value, bool isFirst)? display,
  }) {
    String fmt(double v, bool isFirst) {
      if (display != null) return display(v, isFirst);
      return switch (label) {
        'Jarak' || 'HSR' => fmtKm(v),
        'Work Rate' => fmtMpm(v),
        'Sprint' => '${v.round()}x',
        'Top Speed' => fmtSpeedKmh(v),
        _ => '$v',
      };
    }

    final total = a + b;
    final share1 = total > 0 ? (a / total).clamp(0.0, 1.0) : 0.5;
    return Column(
      children: [
        _halfRow(theme, label, fmt(a, true), fmt(b, false)),
        Padding(
          padding: const EdgeInsets.only(left: 2, right: 2, bottom: 8),
          child: _HalfSplitBar(share1: share1),
        ),
      ],
    );
  }

  Widget _halfRow(
    ThemeData theme,
    String label,
    String a,
    String b, {
    bool header = false,
  }) {
    final style = header
        ? theme.textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w600)
        : theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w600,
            fontFeatures: const [ui.FontFeature.tabularFigures()],
          );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Text(label, style: theme.textTheme.bodySmall),
          ),
          Expanded(
            flex: 3,
            child: Text(a, style: style, textAlign: TextAlign.right),
          ),
          Expanded(
            flex: 3,
            child: Text(b, style: style, textAlign: TextAlign.right),
          ),
        ],
      ),
    );
  }

  Widget _dropChip(ThemeData theme, String label, String value) {
    final negative = value.startsWith('-');
    final fg = theme.colorScheme.onSurface;
    final bg = negative
        ? HavColors.heatPeak.withValues(alpha: 0.10)
        : HavColors.sage.withValues(alpha: 0.20);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(color: fg),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 3),
          Row(
            children: [
              Icon(
                negative
                    ? Icons.arrow_downward_rounded
                    : Icons.arrow_upward_rounded,
                size: 14,
                color: fg,
              ),
              const SizedBox(width: 3),
              Text(
                value,
                style: TextStyle(
                  fontFamily: 'Plus Jakarta Sans',
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: fg,
                  fontFeatures: const [ui.FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Proportional B1 (sage) vs B2 (ink) bar; animated share, numbers stay
/// in the adjacent [_halfRow] text so color never carries meaning alone.
class _HalfSplitBar extends StatelessWidget {
  final double share1;

  const _HalfSplitBar({required this.share1});

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: reduce ? share1 : 0.5, end: share1),
      duration: reduce ? Duration.zero : const Duration(milliseconds: 650),
      curve: Curves.easeOutCubic,
      builder: (context, v, _) => ClipRRect(
        borderRadius: BorderRadius.circular(999),
        child: Row(
          children: [
            Expanded(
              flex: (v * 1000).round().clamp(1, 1000),
              child: Container(
                height: 6,
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [HavColors.sage, HavColors.positiveInk],
                  ),
                ),
              ),
            ),
            Container(width: 2, height: 6, color: HavColors.surface),
            Expanded(
              flex: ((1 - v) * 1000).round().clamp(1, 1000),
              child: Container(height: 6, color: HavColors.ink),
            ),
          ],
        ),
      ),
    );
  }
}
