import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/palette.dart';
import '../../core/theme/widgets.dart';
import '../../core/utils/format.dart';
import '../../data/local/match_store.dart';
import '../../domain/models/attack_direction.dart';
import '../../domain/services/track_interpolation.dart';
import '../../providers.dart';
import 'attack_direction_badge.dart';
import 'pitch_painters.dart';

class MatchReplayTab extends ConsumerWidget {
  final TrackCache? cache;
  final bool cacheLoaded;
  final bool hasVenue;
  final AttackDirection direction;
  final double aspectRatio;

  const MatchReplayTab({
    super.key,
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
