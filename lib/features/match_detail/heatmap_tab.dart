import 'dart:math' as math;

import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/defaults.dart';
import '../../core/constants/palette.dart';
import '../../core/theme/pitch_heatmap_style.dart';
import '../../core/theme/widgets.dart';
import '../../data/local/database.dart';
import '../../data/local/match_store.dart';
import '../../domain/services/pitch_calibrator.dart';
import '../../domain/services/pitch_display.dart';
import '../../domain/models/attack_direction.dart';
import '../../providers.dart';
import 'attack_direction_badge.dart';
import 'pitch_painters.dart';

const _cornerLabels = ['TL', 'TR', 'BR', 'BL'];
const _cornerNames = ['kiri atas', 'kanan atas', 'kanan bawah', 'kiri bawah'];

class MatchHeatmapTab extends ConsumerStatefulWidget {
  final Match match;
  final Venue? venue;
  final TrackCache? cache;
  final bool cacheLoaded;
  final Future<void> Function() onReloadCache;

  const MatchHeatmapTab({
    super.key,
    required this.match,
    required this.venue,
    required this.cache,
    required this.cacheLoaded,
    required this.onReloadCache,
  });

  @override
  ConsumerState<MatchHeatmapTab> createState() => _MatchHeatmapTabState();
}

class _MatchHeatmapTabState extends ConsumerState<MatchHeatmapTab> {
  final _name = TextEditingController();
  final List<LatLng> _plot = [];
  PitchFormat _format = PitchFormat.elevenV11;
  bool _saving = false;
  bool _recalibrating = false;
  PitchPeriod _period = PitchPeriod.all;
  PitchDisplayMode _mode = PitchDisplayMode.heatmap;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _onMapTap(LatLng point) {
    if (_plot.length >= 4 || _saving) return;
    setState(() {
      _plot.add(point);
      _error = null;
    });
  }

  Future<void> _save() async {
    final cache = widget.cache;
    if (cache == null || _plot.length != 4) return;
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Nama venue wajib diisi.');
      return;
    }
    final cornersLatLon = [
      for (final p in _plot) [p.latitude, p.longitude],
    ];
    if (PitchCalibrator.homographyFor(cornersLatLon) == null) {
      setState(
        () =>
            _error = 'Titik sudut tidak valid (segaris). Ulangi plot 4 titik.',
      );
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final repo = ref.read(repositoryProvider);
      final dimensions = VenueCorners(cornersLatLon).dimensionsM;
      final id = await repo.saveVenue(
        name: name,
        format: _format.code,
        lengthM: dimensions.lengthM,
        widthM: dimensions.widthM,
        corners: VenueCorners(cornersLatLon),
      );
      final venues = await repo.allVenues();
      Venue? saved;
      for (final v in venues) {
        if (v.id == id) {
          saved = v;
          break;
        }
      }
      if (saved == null) throw StateError('Venue gagal disimpan.');
      final maxT = cache.points.isNotEmpty
          ? cache.points.last.t
          : math.max(1.0, widget.match.durationSec.toDouble());
      await repo.recomputeMatch(
        widget.match,
        cache,
        saved,
        splits: splitForMatch(widget.match, maxT),
        config: ref.read(settingsProvider).analytics,
      );
      await widget.onReloadCache();
      if (!mounted) return;
      setState(() {
        _saving = false;
        _plot.clear();
        _name.clear();
        _recalibrating = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Venue "$name" disimpan dan dipasang ke match ini.'),
        ),
      );
    } catch (e) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = 'Gagal menyimpan venue: $e';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final cache = widget.cache;
    if (!widget.cacheLoaded) {
      return const Center(
        child: CircularProgressIndicator(color: HavColors.ink),
      );
    }
    if (cache == null || cache.points.isEmpty) {
      return const EmptyState(
        icon: Icons.route_rounded,
        title: 'Data pergerakan tidak tersedia',
        message: 'Cache track match ini tidak ditemukan. Impor ulang file .FIT/.GPX.',
      );
    }
    final venue = widget.venue;
    if (venue == null || _recalibrating) {
      return _buildPlotView(context, cache, venue);
    }
    final pitch = ref.watch(
      periodPitchProvider((
        cache: cache,
        venue: venue,
        match: widget.match,
        period: _period,
      )),
    );
    final dimensions = PitchCalibrator.dimensionsForVenue(venue);
    if (pitch == null || dimensions == null) {
      return _buildPlotView(context, cache, venue, invalidCalibration: true);
    }
    return _buildPitchView(context, pitch, venue, dimensions);
  }

  Widget _buildPitchView(
    BuildContext context,
    PitchDisplayData pitch,
    Venue venue,
    ({double lengthM, double widthM}) dimensions,
  ) {
    final theme = Theme.of(context);
    final format = pitchFormatFromCode(venue.format);
    final split = splitForMatch(widget.match, widget.cache!.points.last.t);

    final startsRight =
        attackDirectionFromCode(widget.match.attackDirection) ==
        AttackDirection.right;
    final direction = startsRight != (_period == PitchPeriod.second)
        ? AttackDirection.right
        : AttackDirection.left;
    final zones = pitch.distribution(split, startsRight);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        StaggerItem(
          index: 0,
          child: HavCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                const HavIconBadge(
                  icon: Icons.stadium_rounded,
                  size: 36,
                  iconSize: 18,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        venue.name,
                        style: theme.textTheme.titleSmall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        '${dimensions.lengthM.round()}×${dimensions.widthM.round()} m',
                        style: theme.textTheme.labelSmall,
                      ),
                    ],
                  ),
                ),
                HavCountPill(format.label),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        StaggerItem(
          index: 1,
          child: HavCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                const HavIconBadge(
                  icon: Icons.near_me_rounded,
                  size: 38,
                  iconSize: 19,
                  radius: 12,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Orientasi serangan',
                        style: theme.textTheme.titleSmall,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        _period == PitchPeriod.all
                            ? 'Arah awal · berbalik setelah jeda'
                            : 'Arah babak terpilih',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                AttackDirectionBadge(direction: direction),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        SegmentedButton<PitchPeriod>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(value: PitchPeriod.all, label: Text('Semua')),
            ButtonSegment(value: PitchPeriod.first, label: Text('Babak 1')),
            ButtonSegment(value: PitchPeriod.second, label: Text('Babak 2')),
          ],
          selected: {_period},
          onSelectionChanged: (v) => setState(() => _period = v.single),
        ),
        const SizedBox(height: 8),
        PitchModeSelector(
          mode: _mode,
          onChanged: (mode) => setState(() => _mode = mode),
        ),
        const SizedBox(height: 12),
        if (pitch.insidePoints.isEmpty) ...[
          const HavNoticeBanner(
            message: 'Tidak ada titik di dalam batas lapangan.',
          ),
          TextButton(
            onPressed: () => setState(() => _recalibrating = true),
            child: const Text('Kalibrasi ulang'),
          ),
        ] else if (_mode == PitchDisplayMode.heatmap &&
            !pitch.insidePoints.any((point) => !point.isEstimated))
          const HavNoticeBanner(
            message: 'Tidak ada titik GPS asli untuk heatmap.',
          ),
        StaggerItem(
          index: 2,
          child: RepaintBoundary(
            child: HavCard(
              padding: const EdgeInsets.all(8),
              child: AspectRatio(
                aspectRatio: dimensions.lengthM / dimensions.widthM,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: CustomPaint(
                    painter: _mode.painter(pitch),
                    child: const SizedBox.expand(),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            icon: const Icon(Icons.fullscreen),
            label: const Text('Layar penuh'),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => _PitchZoom(
                  painter: _mode.painter(pitch),
                  ratio: dimensions.lengthM / dimensions.widthM,
                ),
              ),
            ),
          ),
        ),
        if (zones.isNotEmpty)
          HavCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Waktu di lapangan', style: theme.textTheme.titleMedium),
                Text(
                  'Area terlama · ${zones.entries.take(3).reduce((a, b) => a.value >= b.value ? a : b).key}',
                  style: theme.textTheme.bodySmall,
                ),
                for (final zone in zones.entries)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Row(
                      children: [
                        Expanded(child: Text(zone.key)),
                        Expanded(
                          child: LinearProgressIndicator(
                            value: zone.value,
                            color: HavColors.positiveInk,
                            backgroundColor: HavColors.border,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text('${(zone.value * 100).round()}%'),
                      ],
                    ),
                  ),
                const SizedBox(height: 8),
                Text(
                  'Relatif terhadap arah serangan, tanpa jeda dan celah GPS panjang.',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
        const SizedBox(height: 12),
        if (_mode == PitchDisplayMode.heatmap)
          StaggerItem(
            index: 3,
            child: HavCard(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Intensitas pergerakan',
                          style: theme.textTheme.bodySmall,
                        ),
                      ),
                      IconButton(
                        tooltip: 'Cara membaca heatmap',
                        icon: const Icon(Icons.info_outline),
                        onPressed: () => showModalBottomSheet<void>(
                          context: context,
                          builder: (_) => const SafeArea(
                            child: ListTile(
                              title: Text('Intensitas pergerakan'),
                              subtitle: Text(
                                'Warna menunjukkan kepadatan posisi GPS asli pada periode terpilih. KDE Gaussian menggunakan σ = ${Defaults.kdeSigmaCells} sel.',
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Container(
                    height: 10,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      gradient: const LinearGradient(
                        colors: PitchHeatmapStyle.colors,
                        stops: PitchHeatmapStyle.stops,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Rendah', style: theme.textTheme.labelSmall),
                      Text('Tinggi', style: theme.textTheme.labelSmall),
                    ],
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildPlotView(
    BuildContext context,
    TrackCache cache,
    Venue? venue, {
    bool invalidCalibration = false,
  }) {
    final theme = Theme.of(context);
    final points = ref.watch(gpsPlotPointsProvider(cache));
    if (points.isEmpty) {
      return const EmptyState(
        icon: Icons.route_rounded,
        title: 'Jejak GPS kosong',
        message: 'Sesi ini tidak memiliki koordinat GPS yang bisa ditampilkan.',
      );
    }
    final geo = [for (final p in points) LatLng(p.lat, p.lon)];
    final bounds = LatLngBounds.fromPoints(geo);
    final complete = _plot.length == 4;
    final nextIdx = _plot.length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        StaggerItem(
          index: 0,
          child: HavCard(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const HavIconBadge(
                  icon: Icons.map_rounded,
                  size: 38,
                  iconSize: 19,
                  radius: 12,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        venue == null
                            ? 'Venue belum terpasang'
                            : 'Kalibrasi venue "${venue.name}"',
                        style: theme.textTheme.titleSmall,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        invalidCalibration
                            ? 'Kalibrasi tersimpan tidak valid. Ketuk empat sudut lapangan secara berurutan (TL, TR, BR, BL), lalu simpan.'
                            : 'Ketuk peta 4 kali berurutan: TL (kiri atas), TR (kanan atas), BR (kanan bawah), BL (kiri bawah), lalu simpan.',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        StaggerItem(
          index: 1,
          child: HavCard(
            padding: EdgeInsets.zero,
            child: SizedBox(
              height: 360,
              child: Stack(
                children: [
                  FlutterMap(
                    options: MapOptions(
                      initialCameraFit: CameraFit.bounds(
                        bounds: bounds,
                        padding: const EdgeInsets.all(36),
                        maxZoom: 19,
                      ),
                      interactionOptions: const InteractionOptions(
                        flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                      ),
                      onTap: (_, point) => _onMapTap(point),
                    ),
                    children: [
                      TileLayer(
                        urlTemplate: Defaults.satelliteTileUrl,
                        userAgentPackageName: 'com.havlabs.havfc',
                      ),
                      PolylineLayer(
                        polylines: [
                          Polyline(
                            points: geo,
                            strokeWidth: 3.5,
                            color: HavColors.heatHigh.withValues(alpha: 0.9),
                          ),
                          if (_plot.length >= 2)
                            Polyline(
                              points: complete
                                  ? [..._plot, _plot.first]
                                  : _plot,
                              strokeWidth: 3,
                              color: HavColors.background,
                              borderColor: HavColors.ink,
                              borderStrokeWidth: 1.5,
                            ),
                        ],
                      ),
                      CircleLayer(
                        circles: [
                          for (var i = 0; i < geo.length; i++)
                            CircleMarker(
                              point: geo[i],
                              radius: 3,
                              color: points[i].isEstimated
                                  ? HavColors.background
                                  : HavColors.ink,
                              borderColor: points[i].isEstimated
                                  ? HavColors.ink
                                  : HavColors.background,
                              borderStrokeWidth: 1,
                            ),
                        ],
                      ),
                      MarkerLayer(
                        markers: [
                          for (var i = 0; i < _plot.length; i++)
                            Marker(
                              point: _plot[i],
                              width: 34,
                              height: 34,
                              child: Container(
                                decoration: BoxDecoration(
                                  color: HavColors.ink,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: HavColors.background,
                                    width: 2,
                                  ),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  _cornerLabels[i],
                                  style: const TextStyle(
                                    color: HavColors.background,
                                    fontSize: 9,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                  Positioned(
                    left: 10,
                    top: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: HavColors.ink.withValues(alpha: 0.88),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        complete
                            ? '4/4 sudut lengkap — siap disimpan'
                            : 'Ketuk: ${_cornerLabels[nextIdx]} (${_cornerNames[nextIdx]})',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: HavColors.background,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  const Positioned(
                    right: 8,
                    bottom: 6,
                    child: Text(
                      '© Google — citra satelit',
                      style: TextStyle(
                        fontSize: 9,
                        color: Colors.white,
                        shadows: [Shadow(color: Colors.black, blurRadius: 3)],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        StaggerItem(
          index: 2,
          child: Wrap(
            spacing: 14,
            runSpacing: 6,
            children: [
              _legendDot(HavColors.ink, 'Titik GPS'),
              if (points.any((p) => p.isEstimated))
                _legendDot(HavColors.background, 'Estimasi', outline: true),
              _legendLine(HavColors.heatHigh, 'Rute'),
            ],
          ),
        ),
        const SizedBox(height: 16),
        StaggerItem(
          index: 3,
          child: HavCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Simpan Venue Baru',
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                    HavCountPill('${_plot.length}/4 sudut'),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _name,
                  decoration: const InputDecoration(
                    labelText: 'Nama lapangan (mis. Lapangan Merdeka)',
                  ),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<PitchFormat>(
                  initialValue: _format,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Format lapangan',
                  ),
                  items: [
                    for (final f in PitchFormat.values)
                      DropdownMenuItem(value: f, child: Text(f.label)),
                  ],
                  onChanged: _saving
                      ? null
                      : (f) {
                          if (f != null) setState(() => _format = f);
                        },
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextButton.icon(
                        onPressed: _plot.isEmpty || _saving
                            ? null
                            : () => setState(() => _plot.removeLast()),
                        icon: const Icon(Icons.undo_rounded, size: 16),
                        label: const Text('Hapus titik'),
                      ),
                    ),
                    Expanded(
                      child: TextButton.icon(
                        onPressed: _plot.isEmpty || _saving
                            ? null
                            : () => setState(() => _plot.clear()),
                        icon: const Icon(Icons.refresh_rounded, size: 16),
                        label: const Text('Ulangi'),
                      ),
                    ),
                  ],
                ),
                if (_error != null) ...[
                  const SizedBox(height: 8),
                  HavNoticeBanner(message: _error!, isError: true),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        StaggerItem(
          index: 4,
          child: SizedBox(
            width: double.infinity,
            child: BouncyTap(
              pressedScale: 0.97,
              child: FilledButton.icon(
                onPressed: complete && !_saving ? _save : null,
                icon: _saving
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: HavColors.background,
                        ),
                      )
                    : const Icon(Icons.check_rounded),
                label: const Text('Simpan Venue & Pasang ke Match'),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _legendDot(Color color, String label, {bool outline = false}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: outline ? Border.all(color: HavColors.ink) : null,
          ),
        ),
        const SizedBox(width: 6),
        Text(label, style: Theme.of(context).textTheme.labelSmall),
      ],
    );
  }

  Widget _legendLine(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 16,
          height: 3,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 6),
        Text(label, style: Theme.of(context).textTheme.labelSmall),
      ],
    );
  }
}

class _PitchZoom extends StatefulWidget {
  final CustomPainter painter;
  final double ratio;
  const _PitchZoom({required this.painter, required this.ratio});
  @override
  State<_PitchZoom> createState() => _PitchZoomState();
}

class _PitchZoomState extends State<_PitchZoom> {
  final controller = TransformationController();
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Lapangan'),
      actions: [
        IconButton(
          tooltip: 'Atur ulang zoom',
          onPressed: () => controller.value = Matrix4.identity(),
          icon: const Icon(Icons.zoom_out_map),
        ),
      ],
    ),
    body: SafeArea(
      child: InteractiveViewer(
        transformationController: controller,
        maxScale: 6,
        child: Center(
          child: AspectRatio(
            aspectRatio: widget.ratio,
            child: CustomPaint(painter: widget.painter),
          ),
        ),
      ),
    ),
  );
}
