import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/defaults.dart';
import '../../core/constants/palette.dart';
import '../../core/theme/widgets.dart';
import '../../core/utils/format.dart';
import '../../data/local/database.dart';
import '../../data/local/match_store.dart';
import '../../data/repository.dart';
import '../../domain/models/match_metrics.dart';
import '../../domain/models/track_point.dart';
import '../../providers.dart';
import 'heatmap_tab.dart';
import 'pitch_painters.dart';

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

  @override
  void initState() {
    super.initState();
    _loadCache();
  }

  Future<void> _loadCache() async {
    final cache = await loadCache(ref.read(repositoryProvider), widget.matchId);
    if (!mounted) return;
    setState(() {
      _cache = cache;
      _cacheLoaded = true;
    });
  }

  Match? _findMatch(List<Match>? matches) {
    if (matches == null) return null;
    for (final m in matches) {
      if (m.id == widget.matchId) return m;
    }
    return null;
  }

  Future<void> _editMetadata(Match match) async {
    final title = TextEditingController(text: match.title);
    final position = TextEditingController(text: match.position);
    final scoreFor = TextEditingController(text: '${match.scoreFor}');
    final scoreAgainst = TextEditingController(text: '${match.scoreAgainst}');
    final goals = TextEditingController(text: '${match.goals}');
    final assists = TextEditingController(text: '${match.assists}');
    final rating = TextEditingController(
      text: match.rating == null ? '' : '${match.rating}',
    );
    final notes = TextEditingController(text: match.notes);

    final result = await showDialog<MatchFormData>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit Match'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: title,
                decoration: const InputDecoration(labelText: 'Judul match'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: position,
                decoration: const InputDecoration(labelText: 'Posisi'),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: scoreFor,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Skor tim'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: scoreAgainst,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Skor lawan',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: goals,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Gol'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: assists,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Assist'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: rating,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Rating pribadi (1–10)',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: notes,
                maxLines: 2,
                decoration: const InputDecoration(labelText: 'Catatan'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              int parse(TextEditingController c) =>
                  int.tryParse(c.text.trim()) ?? 0;
              final ratingText = rating.text.trim().replaceAll(',', '.');
              final parsedRating = ratingText.isEmpty
                  ? null
                  : double.tryParse(ratingText)?.clamp(1, 10).toDouble();
              Navigator.pop(
                ctx,
                MatchFormData(
                  title: title.text.trim().isEmpty
                      ? match.title
                      : title.text.trim(),
                  position: position.text.trim(),
                  scoreFor: parse(scoreFor),
                  scoreAgainst: parse(scoreAgainst),
                  goals: parse(goals),
                  assists: parse(assists),
                  rating: parsedRating,
                  notes: notes.text.trim(),
                ),
              );
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );

    title.dispose();
    position.dispose();
    scoreFor.dispose();
    scoreAgainst.dispose();
    goals.dispose();
    assists.dispose();
    rating.dispose();
    notes.dispose();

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
              leading: Icon(
                v.id == match.venueId
                    ? Icons.check_circle
                    : Icons.stadium_outlined,
                color: v.id == match.venueId ? HavColors.sage : null,
              ),
              title: Text(v.name),
              subtitle: Text(
                '${pitchFormatFromCode(v.format).label} • ${v.lengthM.round()}×${v.widthM.round()} m',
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
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(
            16,
            16,
            16,
            16 + MediaQuery.of(ctx).viewInsets.bottom,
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
                  Text(
                    'Babak 1: 0:00 – ${fmtDuration(values.start)}',
                    style: Theme.of(ctx).textTheme.bodySmall,
                  ),
                  Text(
                    'Babak 2 mulai ${fmtDuration(values.end)}',
                    style: Theme.of(ctx).textTheme.bodySmall,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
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
            ],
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
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    Venue? venue;
    for (final v in venues) {
      if (v.id == match.venueId) venue = v;
    }
    final metrics = metricsFromMatch(match);

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(match.title),
          actions: [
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
              icon: const Icon(Icons.delete_outline),
              onPressed: () => _deleteMatch(match),
            ),
          ],
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(56),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: TabBar(
                labelColor: HavColors.background,
                unselectedLabelColor: HavColors.inkSecondary,
                labelStyle: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
                unselectedLabelStyle: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
                indicator: BoxDecoration(
                  color: HavColors.ink,
                  borderRadius: BorderRadius.circular(999),
                ),
                indicatorSize: TabBarIndicatorSize.tab,
                indicatorPadding: const EdgeInsets.symmetric(
                  vertical: 6,
                  horizontal: 2,
                ),
                dividerColor: Colors.transparent,
                splashBorderRadius: BorderRadius.circular(999),
                tabs: const [
                  Tab(text: 'Overview'),
                  Tab(text: 'Heatmap'),
                  Tab(text: '2D Replay'),
                ],
              ),
            ),
          ),
        ),
        body: TabBarView(
          children: [
            _OverviewTab(
              match: match,
              metrics: metrics,
              venueName: venue?.name,
              onEditSplit: () => _editSplit(match),
            ),
            MatchHeatmapTab(
              match: match,
              venue: venue,
              cache: _cache,
              cacheLoaded: _cacheLoaded,
              onReloadCache: _loadCache,
            ),
            _ReplayTab(cache: _cache, hasVenue: venue != null && _cacheLoaded),
          ],
        ),
      ),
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

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final w = (constraints.maxWidth - 10) / 2;
            Widget cell(String label, String value, [String? sub]) => SizedBox(
              width: w,
              child: MetricCard(label: label, value: value, sub: sub),
            );
            return Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                cell('TOTAL JARAK', fmtKm(m.totalDistanceM)),
                cell('TOP SPEED', fmtSpeedKmh(m.topSpeedKmh)),
                cell('SPRINT', '${m.sprintCount}x', fmtKm(m.sprintDistanceM)),
                cell('WORK RATE', fmtMpm(m.workRateMpm)),
                cell('DURASI AKTIF', fmtDuration(m.activeDurationSec)),
                cell('AVG SPEED', fmtSpeedKmh(m.avgSpeedKmh)),
                cell(
                  'AVG HR',
                  m.avgHr == null ? '-' : '${m.avgHr!.round()} bpm',
                ),
                cell(
                  'MAX HR',
                  m.maxHr == null ? '-' : '${m.maxHr!.round()} bpm',
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 14),
        HavCard(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  [
                    fmtDate(match.playedAt),
                    if (match.position.isNotEmpty) 'Posisi ${match.position}',
                    if (match.scoreFor != 0 || match.scoreAgainst != 0)
                      'Skor ${match.scoreFor}–${match.scoreAgainst}',
                    if (match.rating != null)
                      'Rating pribadi ${match.rating!.toStringAsFixed(1)}/10',
                    ?venueName,
                  ].join('\n'),
                  style: theme.textTheme.bodySmall,
                ),
              ),
              if (m.avgX != null)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('Posisi rata-rata', style: theme.textTheme.labelSmall),
                    Text(
                      'x ${(m.avgX! * 100).round()}% • y ${(m.avgY! * 100).round()}%',
                      style: theme.textTheme.titleSmall,
                    ),
                  ],
                ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        SectionHeader(
          'Komparasi Babak',
          trailing: TextButton.icon(
            onPressed: onEditSplit,
            icon: const Icon(Icons.tune, size: 16),
            label: const Text('Atur split'),
          ),
        ),
        HavCard(
          child: Column(
            children: [
              _halfRow(theme, '', 'Babak 1', 'Babak 2', header: true),
              _halfRow(
                theme,
                'Jarak',
                fmtKm(m.half1.distanceM),
                fmtKm(m.half2.distanceM),
              ),
              _halfRow(
                theme,
                'Work Rate',
                fmtMpm(m.half1.workRateMpm),
                fmtMpm(m.half2.workRateMpm),
              ),
              _halfRow(
                theme,
                'HSR',
                fmtKm(m.half1.hsrDistanceM),
                fmtKm(m.half2.hsrDistanceM),
              ),
              _halfRow(
                theme,
                'Sprint',
                '${m.half1.sprintCount}x',
                '${m.half2.sprintCount}x',
              ),
              _halfRow(
                theme,
                'Top Speed',
                fmtSpeedKmh(m.half1.topSpeedKmh),
                fmtSpeedKmh(m.half2.topSpeedKmh),
              ),
              _halfRow(
                theme,
                'Avg HR',
                m.half1.avgHr == null ? '-' : '${m.half1.avgHr!.round()} bpm',
                m.half2.avgHr == null ? '-' : '${m.half2.avgHr!.round()} bpm',
              ),
              const Divider(height: 20),
              Row(
                children: [
                  Expanded(
                    child: _dropChip(
                      theme,
                      'Change Work Rate',
                      fmtPct(m.workRateDropPct),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _dropChip(theme, 'Change HSR', fmtPct(m.hsrDropPct)),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        const SectionHeader('Zona Kecepatan'),
        HavCard(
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
        const SizedBox(height: 20),
        const SectionHeader('Zona Detak Jantung'),
        HavCard(
          child: hrTotal <= 0
              ? Text(
                  'Data heart rate tidak tersedia.',
                  style: theme.textTheme.bodySmall,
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
        ? theme.textTheme.labelSmall
        : theme.textTheme.bodyMedium;
    final bold = header ? style : style?.copyWith(fontWeight: FontWeight.w600);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Text(label, style: theme.textTheme.bodySmall),
          ),
          Expanded(
            flex: 3,
            child: Text(a, style: bold, textAlign: TextAlign.right),
          ),
          Expanded(
            flex: 3,
            child: Text(b, style: bold, textAlign: TextAlign.right),
          ),
        ],
      ),
    );
  }

  Widget _dropChip(ThemeData theme, String label, String value) {
    final negative = value.startsWith('-');
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: (negative ? HavColors.heatHigh : HavColors.sage).withValues(
          alpha: 0.16,
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: theme.textTheme.labelSmall),
          const SizedBox(height: 2),
          Text(value, style: theme.textTheme.titleMedium),
        ],
      ),
    );
  }
}

class _ReplayTab extends StatelessWidget {
  final TrackCache? cache;
  final bool hasVenue;

  const _ReplayTab({required this.cache, required this.hasVenue});

  @override
  Widget build(BuildContext context) {
    final c = cache;
    if (c == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final pitched = c.points.where((p) => p.x != null && p.y != null).toList();
    if (!hasVenue || pitched.isEmpty) {
      return const EmptyState(
        icon: Icons.play_circle_outline,
        title: 'Replay membutuhkan venue',
        message: 'Kalibrasi 4 sudut lapangan pada Venue Library agar pergerakan dapat diproyeksikan ke kanvas 2D.',
      );
    }
    return _ReplayView(points: pitched);
  }
}

class _ReplayView extends StatefulWidget {
  final List<TrackPoint> points;

  const _ReplayView({required this.points});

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
    _t = widget.points.first.t;
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  int _indexAt(double t) {
    var lo = 0, hi = widget.points.length - 1;
    while (lo < hi) {
      final mid = (lo + hi + 1) ~/ 2;
      if (widget.points[mid].t <= t) {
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
    final theme = Theme.of(context);
    final idx = _indexAt(_t);
    final current = widget.points[idx];
    final trailStart = math.max(0, idx - 30);
    final trail = [
      for (var i = trailStart; i <= idx; i++)
        Offset(widget.points[i].x!, widget.points[i].y!),
    ];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        AspectRatio(
          aspectRatio: 105 / 68,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: CustomPaint(
              painter: PitchReplayPainter(
                player: Offset(current.x!, current.y!),
                trail: trail,
              ),
              child: const SizedBox.expand(),
            ),
          ),
        ),
        const SizedBox(height: 14),
        HavCard(
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _stat(
                    theme,
                    'WAKTU',
                    fmtDuration(_t - widget.points.first.t),
                  ),
                  _stat(theme, 'KECEPATAN', fmtSpeedKmh(current.speedMs * 3.6)),
                  _stat(
                    theme,
                    'HR',
                    current.hr == null ? '-' : '${current.hr!.round()} bpm',
                  ),
                  _stat(theme, 'JARAK', fmtKm(current.distanceM)),
                ],
              ),
              Slider(
                value: _t.clamp(_minT, _maxT),
                min: _minT,
                max: _maxT,
                onChanged: (v) => setState(() => _t = v),
              ),
              Row(
                children: [
                  IconButton.filled(
                    onPressed: _togglePlay,
                    style: IconButton.styleFrom(
                      backgroundColor: HavColors.ink,
                      foregroundColor: HavColors.background,
                    ),
                    icon: Icon(_playing ? Icons.pause : Icons.play_arrow),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Wrap(
                      spacing: 6,
                      children: [
                        for (final s in const [1.0, 2.0, 5.0, 10.0])
                          ChoiceChip(
                            label: Text('${s.toInt()}x'),
                            selected: _speed == s,
                            selectedColor: HavColors.sage.withValues(
                              alpha: 0.4,
                            ),
                            onSelected: (_) => setState(() => _speed = s),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _stat(ThemeData theme, String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: theme.textTheme.labelSmall),
        const SizedBox(height: 2),
        Text(value, style: theme.textTheme.titleSmall),
      ],
    );
  }
}
