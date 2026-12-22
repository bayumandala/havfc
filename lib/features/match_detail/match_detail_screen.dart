import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/defaults.dart';
import '../../core/constants/palette.dart';
import '../../core/theme/widgets.dart';
import '../../core/utils/format.dart';
import '../../data/local/database.dart';
import '../../data/local/match_store.dart';
import '../../data/repository.dart';
import '../../domain/models/attack_direction.dart';
import '../../domain/models/match_metrics.dart';
import '../../domain/services/pitch_calibrator.dart';
import '../../domain/services/track_interpolation.dart';
import '../../providers.dart';
import 'heatmap_tab.dart';
import 'pitch_painters.dart';
import 'attack_direction_badge.dart';
import 'match_recap_export_screen.dart';

const _speedZoneColors = [
  HavColors.inkSecondary,
  HavColors.sage,
  HavColors.heatMid,
  HavColors.heatHigh,
  HavColors.heatPeak,
];

const _hrZoneColors = [
  Color(0xFFC8D6C2),
  HavColors.sage,
  HavColors.heatMid,
  HavColors.heatHigh,
  HavColors.heatPeak,
];

class MatchDetailScreen extends ConsumerStatefulWidget {
  final String matchId;

  const MatchDetailScreen({super.key, required this.matchId});

  @override
  ConsumerState<MatchDetailScreen> createState() => _MatchDetailScreenState();
}

class _MatchDetailScreenState extends ConsumerState<MatchDetailScreen> {
  TrackCache? _cache;
  bool _cacheLoaded = false;
  bool _cacheFailed = false;
  int _cacheRequest = 0;

  @override
  void initState() {
    super.initState();
    _loadCache();
  }

  Future<void> _loadCache() async {
    final request = ++_cacheRequest;
    if (_cacheFailed) {
      setState(() {
        _cacheFailed = false;
        _cacheLoaded = false;
      });
    }
    try {
      final cache = await loadCache(
        ref.read(repositoryProvider),
        widget.matchId,
      );
      if (!mounted || request != _cacheRequest) return;
      setState(() {
        _cache = cache;
        _cacheLoaded = true;
      });
    } catch (_) {
      if (!mounted || request != _cacheRequest) return;
      setState(() {
        _cacheFailed = true;
        _cacheLoaded = true;
      });
    }
  }

  Widget _cacheError() => EmptyState(
    icon: Icons.error_outline_rounded,
    title: 'Data pergerakan gagal dimuat',
    message: 'Coba muat kembali data pertandingan ini.',
    action: FilledButton(onPressed: _loadCache, child: const Text('Coba lagi')),
  );

  Match? _findMatch(List<Match>? matches) {
    if (matches == null) return null;
    for (final m in matches) {
      if (m.id == widget.matchId) return m;
    }
    return null;
  }

  Future<void> _editMetadata(Match match) async {
    final result = await showDialog<MatchFormData>(
      context: context,
      builder: (_) => _EditMatchDialog(match: match),
    );

    if (result != null) {
      await ref.read(repositoryProvider).updateMatchMetadata(match.id, result);
    }
  }

  Future<void> _deleteMatch(Match match) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus match?'),
        content: Text('"${match.title}" akan dihapus dari perangkat.'),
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
    if (ok != true) return;
    await ref.read(repositoryProvider).deleteMatch(match.id);
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _assignVenue(Match match, List<Venue> venues) async {
    if (venues.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Belum ada venue. Tambahkan venue dengan 4 sudut lapangan di tab Venues.',
          ),
        ),
      );
      return;
    }
    final selected = await showModalBottomSheet<Venue>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.only(bottom: 16),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Text(
              'Pilih Venue',
              style: Theme.of(ctx).textTheme.titleLarge,
            ),
          ),
          for (final v in venues)
            ListTile(
              leading: HavIconBadge(
                icon: v.id == match.venueId
                    ? Icons.check_circle_rounded
                    : Icons.stadium_rounded,
                size: 38,
                iconSize: 19,
                iconColor: v.id == match.venueId
                    ? HavColors.positiveInk
                    : HavColors.ink,
              ),
              title: Text(v.name),
              subtitle: Text(
                '${pitchFormatFromCode(v.format).label} • ${_venueDimensionsLabel(v)}',
              ),
              onTap: () => Navigator.pop(ctx, v),
            ),
        ],
      ),
    );
    if (selected == null || !mounted) return;

    final repo = ref.read(repositoryProvider);
    final cache = _cache ?? await repo.store.loadTrackCache(match.id);
    if (cache == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Cache track tidak ditemukan. Impor ulang file.'),
          ),
        );
      }
      return;
    }
    final maxT = cache.points.isNotEmpty
        ? cache.points.last.t
        : math.max(1.0, match.durationSec.toDouble());
    try {
      await repo.recomputeMatch(
        match,
        cache,
        selected,
        splits: splitForMatch(match, maxT),
        config: ref.read(settingsProvider).analytics,
      );
      if (!mounted) return;
      await _loadCache();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Venue "${selected.name}" dipasang. Heatmap dan replay dihitung ulang.',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Gagal memasang venue: $e')));
      }
    }
  }

  Future<void> _editSplit(Match match) async {
    final cache = _cache;
    final maxT = cache != null && cache.points.isNotEmpty
        ? cache.points.last.t
        : math.max(1.0, match.durationSec.toDouble());
    final initial = splitForMatch(match, maxT);
    var values = RangeValues(
      initial.firstHalfEndSec.clamp(0, maxT),
      initial.secondHalfStartSec.clamp(0, maxT),
    );
    if (values.end < values.start) {
      values = RangeValues(values.start, values.start);
    }

    final applied = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => SliderTheme(
          data: SliderTheme.of(ctx).copyWith(
            activeTrackColor: HavColors.sage,
            inactiveTrackColor: HavColors.border,
            thumbColor: HavColors.ink,
            overlayColor: HavColors.sage.withValues(alpha: 0.2),
          ),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              16,
              4,
              16,
              20 + MediaQuery.of(ctx).viewInsets.bottom,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Manual Half-Time Split',
                  style: Theme.of(ctx).textTheme.titleLarge,
                ),
                const SizedBox(height: 4),
                Text(
                  'Atur akhir Babak 1 dan mulai Babak 2. Jeda tidak dihitung.',
                  style: Theme.of(ctx).textTheme.bodySmall,
                ),
                const SizedBox(height: 8),
                RangeSlider(
                  values: values,
                  max: maxT,
                  labels: RangeLabels(
                    fmtDuration(values.start),
                    fmtDuration(values.end),
                  ),
                  onChanged: (v) => setSheetState(() {
                    values = RangeValues(
                      v.start.clamp(0, maxT),
                      v.end.clamp(v.start, maxT),
                    );
                  }),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        'Babak 1: 0:00 – ${fmtDuration(values.start)}',
                        style: Theme.of(ctx).textTheme.labelSmall?.copyWith(
                          fontFeatures: const [ui.FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        'Babak 2 mulai ${fmtDuration(values.end)}',
                        style: Theme.of(ctx).textTheme.labelSmall?.copyWith(
                          fontFeatures: const [ui.FontFeature.tabularFigures()],
                        ),
                        textAlign: TextAlign.right,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: BouncyTap(
                    pressedScale: 0.97,
                    child: FilledButton(
                      onPressed: () async {
                        final repo = ref.read(repositoryProvider);
                        final config = ref.read(settingsProvider).analytics;
                        await recomputeMatchInPlace(
                          repo,
                          match,
                          splits: SplitConfig(
                            firstHalfEndSec: values.start,
                            secondHalfStartSec: values.end,
                          ),
                          config: config,
                        );
                        if (ctx.mounted) Navigator.pop(ctx, true);
                      },
                      child: const Text('Terapkan Split'),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (applied == true && mounted) await _loadCache();
  }

  @override
  Widget build(BuildContext context) {
    final matches = ref.watch(matchesProvider).value;
    final venues = ref.watch(venuesProvider).value ?? const <Venue>[];
    final match = _findMatch(matches);

    if (match == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(
          child: CircularProgressIndicator(color: HavColors.ink),
        ),
      );
    }

    Venue? venue;
    for (final v in venues) {
      if (v.id == match.venueId) venue = v;
    }
    final dimensions = PitchCalibrator.dimensionsForVenue(venue);
    final metrics = metricsFromMatch(match);

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            match.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          actions: [
            IconButton(
              tooltip: 'Export Match Recap',
              icon: const Icon(Icons.download_for_offline_outlined),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => MatchRecapExportScreen(
                    match: match,
                    metrics: metrics,
                    cache: _cache,
                    venue: venue,
                  ),
                ),
              ),
            ),
            IconButton(
              tooltip: 'Atur venue',
              icon: const Icon(Icons.stadium_outlined),
              onPressed: () => _assignVenue(match, venues),
            ),
            IconButton(
              tooltip: 'Edit metadata',
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => _editMetadata(match),
            ),
            IconButton(
              tooltip: 'Hapus match',
              icon: const Icon(Icons.delete_outline_rounded),
              onPressed: () => _deleteMatch(match),
            ),
          ],
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(kMinInteractiveDimension + 18),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: Container(
                height: kMinInteractiveDimension + 8,
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: HavColors.border.withValues(alpha: 0.65),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: TabBar(
                  isScrollable: true,
                  tabAlignment: TabAlignment.start,
                  labelColor: HavColors.ink,
                  unselectedLabelColor: HavColors.inkSecondary,
                  labelStyle: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                  unselectedLabelStyle: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                  indicator: BoxDecoration(
                    color: HavColors.surface,
                    borderRadius: BorderRadius.circular(999),
                    boxShadow: [
                      BoxShadow(
                        color: HavColors.ink.withValues(alpha: 0.08),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  indicatorSize: TabBarIndicatorSize.tab,
                  dividerColor: Colors.transparent,
                  splashBorderRadius: BorderRadius.circular(999),
                  tabs: const [
                    Tab(
                      height: kMinInteractiveDimension,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.dashboard_rounded, size: 16),
                          SizedBox(width: 6),
                          Text('Overview'),
                        ],
                      ),
                    ),
                    Tab(
                      height: kMinInteractiveDimension,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.whatshot_rounded, size: 16),
                          SizedBox(width: 6),
                          Text('Heatmap'),
                        ],
                      ),
                    ),
                    Tab(
                      height: kMinInteractiveDimension,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.play_circle_rounded, size: 16),
                          SizedBox(width: 6),
                          Text('2D Replay'),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        body: SafeArea(
          top: false,
          child: HavPageBody(
            child: TabBarView(
              children: [
                _OverviewTab(
                  match: match,
                  metrics: metrics,
                  venueName: venue?.name,
                  onEditSplit: () => _editSplit(match),
                ),
                if (_cacheFailed)
                  _cacheError()
                else
                  MatchHeatmapTab(
                    match: match,
                    venue: venue,
                    cache: _cache,
                    cacheLoaded: _cacheLoaded,
                    onReloadCache: _loadCache,
                  ),
                if (_cacheFailed)
                  _cacheError()
                else
                  _ReplayTab(
                    cache: _cache,
                    cacheLoaded: _cacheLoaded,
                    hasVenue: venue != null,
                    direction: attackDirectionFromCode(match.attackDirection),
                    aspectRatio: dimensions == null
                        ? defaultPitchAspectRatio
                        : dimensions.lengthM / dimensions.widthM,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EditMatchDialog extends StatefulWidget {
  final Match match;

  const _EditMatchDialog({required this.match});

  @override
  State<_EditMatchDialog> createState() => _EditMatchDialogState();
}

class _EditMatchDialogState extends State<_EditMatchDialog> {
  late final TextEditingController _title;
  late final TextEditingController _position;
  late final TextEditingController _scoreFor;
  late final TextEditingController _scoreAgainst;
  late final TextEditingController _goals;
  late final TextEditingController _assists;
  late final TextEditingController _rating;
  late final TextEditingController _notes;

  @override
  void initState() {
    super.initState();
    final m = widget.match;
    _title = TextEditingController(text: m.title);
    _position = TextEditingController(text: m.position);
    _scoreFor = TextEditingController(text: '${m.scoreFor}');
    _scoreAgainst = TextEditingController(text: '${m.scoreAgainst}');
    _goals = TextEditingController(text: '${m.goals}');
    _assists = TextEditingController(text: '${m.assists}');
    _rating = TextEditingController(
      text: m.rating == null ? '' : '${m.rating}',
    );
    _notes = TextEditingController(text: m.notes);
  }

  @override
  void dispose() {
    // Disposing in State ensures controllers outlive the dialog exit transition.
    _title.dispose();
    _position.dispose();
    _scoreFor.dispose();
    _scoreAgainst.dispose();
    _goals.dispose();
    _assists.dispose();
    _rating.dispose();
    _notes.dispose();
    super.dispose();
  }

  void _save() {
    int parse(TextEditingController c) => int.tryParse(c.text.trim()) ?? 0;
    final ratingText = _rating.text.trim().replaceAll(',', '.');
    final parsedRating = ratingText.isEmpty
        ? null
        : double.tryParse(ratingText)?.clamp(1, 10).toDouble();
    Navigator.pop(
      context,
      MatchFormData(
        title: _title.text.trim().isEmpty
            ? widget.match.title
            : _title.text.trim(),
        position: _position.text.trim(),
        scoreFor: parse(_scoreFor),
        scoreAgainst: parse(_scoreAgainst),
        goals: parse(_goals),
        assists: parse(_assists),
        rating: parsedRating,
        notes: _notes.text.trim(),
        attackDirection: attackDirectionFromCode(widget.match.attackDirection),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Edit Match'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _title,
              decoration: const InputDecoration(labelText: 'Judul match'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _position,
              decoration: const InputDecoration(labelText: 'Posisi'),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _scoreFor,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Skor tim'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _scoreAgainst,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Skor lawan'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _goals,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Gol'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _assists,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Assist'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _rating,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Rating pribadi (1–10)',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _notes,
              maxLines: 2,
              decoration: const InputDecoration(labelText: 'Catatan'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(onPressed: _save, child: const Text('Simpan')),
      ],
    );
  }
}

class _OverviewTab extends StatelessWidget {
  final Match match;
  final MatchMetrics? metrics;
  final String? venueName;
  final VoidCallback onEditSplit;

  const _OverviewTab({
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
    final hasScore = match.scoreFor > 0 || match.scoreAgainst > 0;
    String resultLabel = 'MATCH';
    if (hasScore) {
      if (match.scoreFor > match.scoreAgainst) {
        resultLabel = 'MENANG';
      } else if (match.scoreFor < match.scoreAgainst) {
        resultLabel = 'KALAH';
      } else {
        resultLabel = 'SERI';
      }
    }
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
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    if (hasScore) ...[
                      Text(
                        '${match.scoreFor} – ${match.scoreAgainst}',
                        style: const TextStyle(
                          fontFamily: 'Plus Jakarta Sans',
                          fontSize: 28,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.6,
                          color: HavColors.background,
                          fontFeatures: [ui.FontFeature.tabularFigures()],
                        ),
                      ),
                      const SizedBox(width: 12),
                    ],
                    Expanded(
                      child: Text(
                        metaParts.join(' • '),
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12,
                          color: HavColors.background.withValues(alpha: 0.78),
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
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
        const SizedBox(height: 14),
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
                                  color: HavColors.inkSecondary,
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
                                  color: HavColors.inkSecondary,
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
                              color: HavColors.ink,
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
            'Komparasi Babak',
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
    final fg = negative ? HavColors.heatPeak : HavColors.positiveInk;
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

class _ReplayTab extends ConsumerWidget {
  final TrackCache? cache;
  final bool cacheLoaded;
  final bool hasVenue;
  final AttackDirection direction;
  final double aspectRatio;

  const _ReplayTab({
    required this.cache,
    required this.cacheLoaded,
    required this.hasVenue,
    required this.direction,
    required this.aspectRatio,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!cacheLoaded) {
      return const Center(
        child: CircularProgressIndicator(color: HavColors.ink),
      );
    }
    final c = cache;
    if (c == null || c.points.isEmpty) {
      return const EmptyState(
        icon: Icons.route_rounded,
        title: 'Data pergerakan tidak tersedia',
        message: 'Cache track match ini tidak ditemukan. Impor ulang file .FIT/.GPX.',
      );
    }
    final pitched = ref.watch(replayPointsProvider(c));
    if (!hasVenue || pitched.isEmpty) {
      return const EmptyState(
        icon: Icons.play_circle_outline_rounded,
        title: 'Replay membutuhkan venue',
        message: 'Kalibrasi 4 sudut lapangan pada tab Heatmap atau Venues agar pergerakan dapat diproyeksikan ke kanvas 2D.',
      );
    }
    return _ReplayView(
      key: ObjectKey(c),
      points: pitched,
      telemetry: ref.watch(replayTelemetryProvider(c)),
      direction: direction,
      aspectRatio: aspectRatio,
    );
  }
}

class _ReplayView extends StatefulWidget {
  final List<DisplayTrackPoint> points;
  final ReplayTelemetry telemetry;
  final AttackDirection direction;
  final double aspectRatio;

  const _ReplayView({
    super.key,
    required this.points,
    required this.telemetry,
    required this.direction,
    required this.aspectRatio,
  });

  @override
  State<_ReplayView> createState() => _ReplayViewState();
}

class _ReplayViewState extends State<_ReplayView> {
  late double _t;
  bool _playing = false;
  double _speed = 1;
  Timer? _timer;
  DateTime _lastTick = DateTime.now();

  double get _minT => widget.points.first.t;
  double get _maxT {
    final last = widget.points.last.t;
    return last > _minT ? last : _minT + 1;
  }

  @override
  void initState() {
    super.initState();
    _t = _minT;
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  int _indexAt() {
    var lo = 0, hi = widget.points.length - 1;
    while (lo < hi) {
      final mid = (lo + hi + 1) ~/ 2;
      if (widget.points[mid].t <= _t) {
        lo = mid;
      } else {
        hi = mid - 1;
      }
    }
    return lo;
  }

  void _togglePlay() {
    if (_playing) {
      _timer?.cancel();
      setState(() => _playing = false);
      return;
    }
    if (_t >= _maxT) _t = _minT;
    _lastTick = DateTime.now();
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(milliseconds: 33), (_) {
      final now = DateTime.now();
      final dt = now.difference(_lastTick).inMilliseconds / 1000.0;
      _lastTick = now;
      setState(() {
        _t += dt * _speed;
        if (_t >= _maxT) {
          _t = _maxT;
          _playing = false;
          _timer?.cancel();
        }
      });
    });
    setState(() => _playing = true);
  }

  @override
  Widget build(BuildContext context) {
    final idx = _indexAt();
    final current = widget.points[idx];
    final observed = widget.telemetry.at(_t);
    final hr = observed?.hr;
    final trailStart = math.max(0, idx - 30);
    final trail = [
      for (var i = trailStart; i <= idx; i++)
        Offset(widget.points[i].x!, widget.points[i].y!),
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        StaggerItem(
          index: 0,
          child: RepaintBoundary(
            child: HavCard(
              padding: const EdgeInsets.all(8),
              child: AspectRatio(
                aspectRatio: widget.aspectRatio,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Stack(
                    children: [
                      CustomPaint(
                        painter: PitchReplayPainter(
                          player: Offset(current.x!, current.y!),
                          trail: trail,
                          isEstimated: current.isEstimated,
                        ),
                        child: const SizedBox.expand(),
                      ),
                      if (current.isEstimated)
                        const Positioned(
                          left: 12,
                          bottom: 12,
                          child: HavCountPill('Posisi estimasi'),
                        ),
                      Positioned(
                        top: 12,
                        right: 12,
                        child: AttackDirectionBadge(
                          direction: widget.direction,
                          prefix: 'Serang ke',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        StaggerItem(
          index: 1,
          child: HavStripCard(
            metrics: [
              HavStripMetric(
                label: 'Waktu',
                value: fmtDuration(_t - widget.points.first.t),
              ),
              HavStripMetric(
                label: 'Speed',
                value: observed == null ? '-' : fmtSpeedKmh(observed.speedKmh),
              ),
              HavStripMetric(
                label: 'HR',
                value: hr == null ? '-' : '${hr.round()} bpm',
              ),
              HavStripMetric(
                label: 'Jarak',
                value: observed == null ? '-' : fmtKm(observed.distanceM),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        StaggerItem(
          index: 2,
          child: HavCard(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
            child: SliderTheme(
              data: SliderTheme.of(context).copyWith(
                activeTrackColor: HavColors.sage,
                inactiveTrackColor: HavColors.border,
                thumbColor: HavColors.ink,
                overlayColor: HavColors.sage.withValues(alpha: 0.2),
              ),
              child: Column(
                children: [
                  SizedBox(
                    height: kMinInteractiveDimension,
                    child: Slider(
                      value: _t.clamp(_minT, _maxT),
                      min: _minT,
                      max: _maxT,
                      onChanged: (v) => setState(() => _t = v),
                    ),
                  ),
                  Row(
                    children: [
                      BouncyTap(
                        pressedScale: 0.92,
                        child: IconButton.filled(
                          onPressed: _togglePlay,
                          style: IconButton.styleFrom(
                            backgroundColor: HavColors.ink,
                            foregroundColor: HavColors.background,
                            minimumSize: const Size.square(
                              kMinInteractiveDimension,
                            ),
                          ),
                          icon: Icon(
                            _playing
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            for (final s in const [1.0, 2.0, 5.0, 10.0])
                              Material(
                                color: _speed == s
                                    ? HavColors.ink
                                    : HavColors.background,
                                shape: StadiumBorder(
                                  side: BorderSide(
                                    color: _speed == s
                                        ? HavColors.ink
                                        : HavColors.border,
                                  ),
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: InkWell(
                                  onTap: () => setState(() => _speed = s),
                                  child: Container(
                                    alignment: Alignment.center,
                                    constraints: const BoxConstraints.tightFor(
                                      width: kMinInteractiveDimension,
                                      height: kMinInteractiveDimension,
                                    ),
                                    child: Text(
                                      '${s.toInt()}x',
                                      style: TextStyle(
                                        fontFamily: 'Plus Jakarta Sans',
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: _speed == s
                                            ? HavColors.background
                                            : HavColors.inkSecondary,
                                        fontFeatures: const [
                                          ui.FontFeature.tabularFigures(),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

String _venueDimensionsLabel(Venue venue) {
  final dimensions = PitchCalibrator.dimensionsForVenue(venue);
  if (dimensions == null) return 'Perlu kalibrasi';
  return '${dimensions.lengthM.round()}?${dimensions.widthM.round()} m';
}
