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
import '../../providers.dart';
import 'edit_match_dialog.dart';
import 'heatmap_tab.dart';
import 'match_recap_export_screen.dart';
import 'overview_tab.dart';
import 'pitch_painters.dart';
import 'replay_tab.dart';

class MatchDetailScreen extends ConsumerStatefulWidget {
  final String matchId;

  final TrackCache? initialCache;
  const MatchDetailScreen({
    super.key,
    required this.matchId,
    this.initialCache,
  });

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
    _cache = widget.initialCache;
    _cacheLoaded = _cache != null;
    if (!_cacheLoaded) _loadCache();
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
      builder: (_) => EditMatchDialog(match: match),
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
    final history = ref.watch(matchesProvider);
    final matches = history.value;
    final venues = ref.watch(venuesProvider).value ?? const <Venue>[];
    final match = _findMatch(matches);

    if (match == null) {
      return Scaffold(
        appBar: AppBar(),
        body: SafeArea(
          child: history.hasError
              ? HavErrorState(
                  title: 'Gagal memuat laga',
                  detail: 'Coba muat ulang riwayat.',
                  onRetry: () => ref.invalidate(matchesProvider),
                )
              : history.isLoading
              ? const Center(child: CircularProgressIndicator())
              : const EmptyState(
                  icon: Icons.sports_soccer_outlined,
                  title: 'Laga tidak ditemukan',
                  message: 'Periksa riwayat pertandingan akun aktif.',
                ),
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
        body: NestedScrollView(
          headerSliverBuilder: (context, scrolled) => [
            SliverAppBar(
              pinned: true,
              floating: true,
              forceElevated: scrolled,
              expandedHeight: kToolbarHeight + kMinInteractiveDimension + 50,
              title: Text(
                match.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              actions: [
                IconButton(
                  tooltip: 'Bagikan rekap',
                  icon: const Icon(Icons.ios_share_rounded),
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
                  tooltip: 'Edit metadata',
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: () => _editMetadata(match),
                ),
                PopupMenuButton<String>(
                  tooltip: 'Opsi laga',
                  onSelected: (action) {
                    switch (action) {
                      case 'venue':
                        _assignVenue(match, venues);
                      case 'delete':
                        _deleteMatch(match);
                    }
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'venue', child: Text('Atur lapangan')),
                    PopupMenuItem(value: 'delete', child: Text('Hapus laga')),
                  ],
                ),
              ],
              bottom: PreferredSize(
                preferredSize: const Size.fromHeight(
                  kMinInteractiveDimension + 18,
                ),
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
                              Text('Ringkasan'),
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
                              Text('Replay'),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
          body: SafeArea(
            top: false,
            child: HavPageBody(
              child: TabBarView(
                children: [
                  MatchOverviewTab(
                    pitchPreview:
                        _cache == null ||
                            venue == null ||
                            !_cache!.kde.any((v) => v > 0)
                        ? null
                        : Builder(
                            builder: (context) => Padding(
                              padding: const EdgeInsets.only(top: 16),
                              child: InkWell(
                                onTap: () =>
                                    DefaultTabController.of(context)
                                        .animateTo(1),
                                child: Hero(
                                  tag: 'pitch-${match.id}',
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(16),
                                    child: AspectRatio(
                                      aspectRatio: dimensions == null
                                          ? defaultPitchAspectRatio
                                          : dimensions.lengthM /
                                                dimensions.widthM,
                                      child: CustomPaint(
                                        painter: PitchHeatmapPainter(
                                          grid: _cache!.kde,
                                          cols: _cache!.kdeCols,
                                          rows: _cache!.kdeRows,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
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
                    MatchReplayTab(
                      match: match,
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
      ),
    );
  }
}

String _venueDimensionsLabel(Venue venue) {
  final dimensions = PitchCalibrator.dimensionsForVenue(venue);
  if (dimensions == null) return 'Perlu kalibrasi';
  return '${dimensions.lengthM.round()}?${dimensions.widthM.round()} m';
}
