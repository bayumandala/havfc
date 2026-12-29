import 'package:flutter/services.dart';

import '../../data/local/database.dart';
import '../../core/constants/defaults.dart';
import '../../domain/services/pitch_calibrator.dart';
import '../../domain/services/pitch_display.dart';
import '../../domain/services/track_interpolation.dart';
import '../match_detail/pitch_painters.dart';
import '../match_detail/match_detail_screen.dart';
import '../garmin_sync/garmin_activities_screen.dart';
import '../intervals_sync/intervals_activities_screen.dart';

import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/palette.dart';
import '../../core/theme/widgets.dart';
import '../../core/utils/format.dart';
import '../../data/repository.dart';
import '../../domain/models/attack_direction.dart';
import '../../domain/models/match_metrics.dart';
import '../../domain/services/analytics_engine.dart';
import '../../providers.dart';
import 'import_service.dart';

class ImportMatchScreen extends ConsumerStatefulWidget {
  const ImportMatchScreen({super.key});

  @override
  ConsumerState<ImportMatchScreen> createState() => _ImportMatchScreenState();
}

class _ImportMatchScreenState extends ConsumerState<ImportMatchScreen> {
  int _step = 0;
  Venue? _venue;
  ProcessedImport? _preview;
  bool _processing = false;
  void _go(int next) {
    FocusScope.of(context).unfocus();
    if (next == 2 && _rating.text.trim().isNotEmpty) {
      final rating = double.tryParse(_rating.text.trim().replaceAll(',', '.'));
      if (rating == null || !rating.isFinite || rating < 1 || rating > 10) {
        setState(() => _error = 'Rating harus berada di antara 1 dan 10.');
        return;
      }
    }
    if (next == 2 &&
        _venue != null &&
        VenueCorners.fromVenue(_venue!).homography == null) {
      setState(
        () => _error = 'Kalibrasi lapangan belum valid. Pilih lapangan lain.',
      );
      return;
    }
    if (next == 3) {
      try {
        _preview = _prepare(_processed!);
      } catch (_) {
        setState(
          () => _error =
              'Pratinjau gagal dibuat. Periksa lapangan dan pembagian babak.',
        );
        return;
      }
    }
    setState(() {
      _step = next;
      _error = null;
    });
  }

  String? _error;
  ProcessedImport? _processed;
  late RangeValues _splits;
  double _totalDuration = 1;
  AttackDirection _attackDirection = AttackDirection.right;

  final _title = TextEditingController(text: 'Fun Football');
  final _position = TextEditingController();
  final _scoreFor = TextEditingController();
  final _scoreAgainst = TextEditingController();
  final _goals = TextEditingController(text: '0');
  final _assists = TextEditingController(text: '0');
  final _rating = TextEditingController();
  final _notes = TextEditingController();

  @override
  void dispose() {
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

  int _intOf(TextEditingController c) =>
      (int.tryParse(c.text.trim()) ?? 0).clamp(0, 999).toInt();
  double? _ratingOf(TextEditingController c) {
    final text = c.text.trim().replaceAll(',', '.');
    if (text.isEmpty) return null;
    return double.tryParse(text)?.clamp(1, 10).toDouble();
  }

  Future<void> _pickFile() async {
    if (_processing) return;
    setState(() {
      _error = null;
      _processing = true;
    });
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['fit', 'gpx'],
      );
      if (files.isEmpty) return;
      final f = files.single;
      final Uint8List bytes;
      try {
        bytes = await f.readAsBytes();
      } catch (_) {
        if (mounted) setState(() => _error = 'File tidak dapat dibaca.');
        return;
      }

      if (!mounted) return;
      final pipeline = MatchPipeline(ref.read(repositoryProvider));
      final settings = ref.read(settingsProvider);
      final processed = await pipeline.process(
        bytes,
        f.name,
        config: settings.analytics,
      );
      if (!mounted) return;
      setState(() {
        _processed = processed;
        _venue = processed.venue;
        _step = 1;
        _totalDuration = processed.totalDurationSec > 0
            ? processed.totalDurationSec
            : 1;
        _splits = RangeValues(
          processed.splits.firstHalfEndSec.clamp(0, _totalDuration),
          processed.splits.secondHalfStartSec.clamp(0, _totalDuration),
        );
      });
    } catch (e) {
      if (mounted) {
        setState(
          () => _error = e is FormatException ? e.message : 'Rekaman tidak dapat dibaca. Pilih berkas FIT atau GPX yang valid.',
        );
      }
    } finally {
      if (mounted) setState(() => _processing = false);
    }
  }

  ProcessedImport _prepare(ProcessedImport p) {
    final projection = _venue == null
        ? null
        : VenueCorners.fromVenue(_venue!).homography;
    final points = projection == null
        ? p.points
        : PitchCalibrator.project(p.points, projection);
    final settings = ref.read(settingsProvider);
    final split = SplitConfig(
      firstHalfEndSec: _splits.start,
      secondHalfStartSec: _splits.end,
    );
    final metrics = AnalyticsEngine.compute(
      points,
      split,
      config: settings.analytics,
    );
    return ProcessedImport(
      fileName: p.fileName,
      bytes: p.bytes,
      startTime: p.startTime,
      points: points,
      venue: _venue,
      metrics: metrics,
      splits: split,
      lapBoundaries: p.lapBoundaries,
      totalDurationSec: p.totalDurationSec,
      sourceFormat: p.sourceFormat,
    );
  }

  Future<void> _save() async {
    final updated = _preview;
    if (updated == null || _processing) return;
    setState(() => _processing = true);
    try {
      final repo = ref.read(repositoryProvider);
      final pipeline = MatchPipeline(repo);
      final userId = repo.activeUserId;
      final id = await pipeline.save(
        updated,
        MatchFormData(
          title: _title.text.trim().isEmpty ? 'Match' : _title.text.trim(),
          position: _position.text.trim(),
          scoreRecorded:
              _scoreFor.text.trim().isNotEmpty ||
              _scoreAgainst.text.trim().isNotEmpty,
          scoreFor: _intOf(_scoreFor),
          scoreAgainst: _intOf(_scoreAgainst),
          goals: _intOf(_goals),
          assists: _intOf(_assists),
          rating: _ratingOf(_rating),
          notes: _notes.text.trim(),
          attackDirection: _attackDirection,
        ),
        userId: userId,
      );
      if (!mounted) return;
      HapticFeedback.lightImpact();
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => MatchDetailScreen(matchId: id)),
      );
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Row(
            children: [
              Icon(Icons.check_circle_outline),
              SizedBox(width: 8),
              Expanded(child: Text('Pertandingan tersimpan')),
            ],
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        setState(() {
          _processing = false;
          _error = 'Pertandingan belum tersimpan. Coba lagi.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = _processed;
    final favorites = ref.watch(journalProvider).favorites;
    final venues = [...ref.watch(venuesProvider).value ?? const <Venue>[]];
    bool favorite(Venue v) => favorites.contains('${v.userId}/${v.id}');
    venues.sort(
      (a, b) => favorite(a) == favorite(b)
          ? a.name.compareTo(b.name)
          : favorite(a)
          ? -1
          : 1,
    );
    const stages = ['Sumber', 'Detail pertandingan', 'Babak', 'Pratinjau'];
    return PopScope(
      canPop: _step == 0 && !_processing,
      onPopInvokedWithResult: (popped, result) {
        if (!popped && !_processing && _step > 0) _go(_step - 1);
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text('Impor pertandingan'),
          leading: BackButton(
            onPressed: _processing
                ? null
                : () {
                    if (_step == 0) {
                      Navigator.pop(context);
                    } else {
                      _go(_step - 1);
                    }
                  },
          ),
        ),
        bottomNavigationBar: (_step == 0 && p == null)
            ? null
            : SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: FilledButton.icon(
                    onPressed: _processing
                        ? null
                        : _step == 3
                        ? _save
                        : () => _go(_step + 1),
                    icon: Icon(
                      _step == 3 ? Icons.check_rounded : Icons.arrow_forward,
                    ),
                    label: Text(_step == 3 ? 'Simpan pertandingan' : 'Lanjut'),
                  ),
                ),
              ),
        body: SafeArea(
          child: HavPageBody(
            child: ListView(
              key: ValueKey(_step),
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              children: [
                Text(
                  '${_step + 1} dari 4 · ${stages[_step]}',
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 12),
                LinearProgressIndicator(
                  value: (_step + 1) / 4,
                  color: HavColors.sage,
                ),
                const SizedBox(height: 16),
                if (_step == 0) ...[
                  StaggerItem(
                    index: 0,
                    child: HavCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const HavIconBadge(
                                icon: Icons.upload_file_rounded,
                                size: 40,
                                iconSize: 20,
                                radius: 12,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Rekaman GPS',
                                      style: theme.textTheme.titleMedium,
                                    ),
                                    Text(
                                      'Pilih rekaman .FIT atau .GPX dari jam tangan.',
                                      style: theme.textTheme.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          SizedBox(
                            width: double.infinity,
                            child: BouncyTap(
                              pressedScale: 0.97,
                              child: OutlinedButton.icon(
                                onPressed: _processing ? null : _pickFile,
                                icon: Icon(
                                  p == null
                                      ? Icons.folder_open_rounded
                                      : Icons.swap_horiz_rounded,
                                  size: 18,
                                ),
                                label: Text(
                                  p == null
                                      ? 'Pilih file .FIT / .GPX'
                                      : 'Ganti file (${p.fileName})',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const ProfileGarminCard(),
                  const SizedBox(height: 12),
                  const ProfileIntervalsCard(),
                ],
                if (_error != null)
                  HavNoticeBanner(message: _error!, isError: true),
                if (_processing) ...[
                  const SizedBox(height: 28),
                  const Center(
                    child: CircularProgressIndicator(color: HavColors.ink),
                  ),
                  const SizedBox(height: 10),
                  Center(
                    child: Text(
                      _step == 3
                          ? 'Menyimpan pertandingan…'
                          : 'Membaca rekaman GPS…',
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                ],
                if (p != null && _step == 1) ...[
                  StaggerItem(
                    index: 3,
                    child: SectionHeader(
                      'Informasi laga',
                      trailing: HavCountPill(p.sourceFormat.toUpperCase()),
                    ),
                  ),
                  StaggerItem(
                    index: 4,
                    child: HavCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${fmtDate(p.startTime)} · ${TimeOfDay.fromDateTime(p.startTime.toLocal()).format(context)}',
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontFeatures: const [
                                ui.FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          if (venues.isNotEmpty)
                            DropdownButtonFormField<String>(
                              isExpanded: true,
                              initialValue:
                                  venues.any((v) => v.id == _venue?.id)
                                  ? _venue?.id
                                  : null,
                              decoration: const InputDecoration(
                                labelText: 'Lapangan dan format',
                              ),
                              items: [
                                for (final v in venues)
                                  DropdownMenuItem(
                                    value: v.id,
                                    child: Text(
                                      '${v.name} · ${pitchFormatFromCode(v.format).label}${favorite(v) ? ' · Favorit' : ''}',
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                              ],
                              onChanged: (id) => setState(
                                () => _venue = venues.firstWhere(
                                  (v) => v.id == id,
                                ),
                              ),
                            ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _title,
                            decoration: const InputDecoration(
                              labelText: 'Judul laga',
                            ),
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            controller: _position,
                            decoration: const InputDecoration(
                              labelText: 'Posisi bermain (mis. CM, RW, CB)',
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'Kosongkan kedua skor jika hasil belum diketahui.',
                            style: theme.textTheme.bodySmall,
                          ),
                          for (final (controller, label) in [
                            (_scoreFor, 'Skor tim'),
                            (_scoreAgainst, 'Skor lawan'),
                          ])
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 6),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: TextField(
                                      controller: controller,
                                      keyboardType: TextInputType.number,
                                      inputFormatters: [
                                        FilteringTextInputFormatter.digitsOnly,
                                        LengthLimitingTextInputFormatter(3),
                                      ],
                                      decoration: InputDecoration(
                                        labelText: label,
                                      ),
                                    ),
                                  ),
                                  for (final delta in [-1, 1])
                                    IconButton(
                                      tooltip: delta > 0
                                          ? 'Tambah $label'
                                          : 'Kurangi $label',
                                      onPressed: () => controller.text =
                                          (_intOf(controller) + delta)
                                              .clamp(0, 999)
                                              .toString(),
                                      icon: Icon(
                                        delta > 0 ? Icons.add : Icons.remove,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _goals,
                                  keyboardType: TextInputType.number,
                                  decoration: const InputDecoration(
                                    labelText: 'Gol',
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: TextField(
                                  controller: _assists,
                                  keyboardType: TextInputType.number,
                                  decoration: const InputDecoration(
                                    labelText: 'Assist',
                                  ),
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
                              labelText: 'Rating pribadi (1–10, opsional)',
                            ),
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            controller: _notes,
                            maxLines: 2,
                            decoration: const InputDecoration(
                              labelText: 'Catatan evaluasi',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                ],
                if (_step == 2) ...[
                  const StaggerItem(
                    index: 5,
                    child: SectionHeader('Orientasi Serangan'),
                  ),
                  StaggerItem(
                    index: 6,
                    child: HavCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Pada Babak 1, tim Anda menyerang ke arah mana?',
                            style: theme.textTheme.titleSmall,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Arah ini ditampilkan pada heatmap dan 2D replay.',
                            style: theme.textTheme.bodySmall,
                          ),
                          const SizedBox(height: 14),
                          AspectRatio(
                            aspectRatio: 2.5,
                            child: CustomPaint(
                              painter: const PitchReplayPainter(),
                              child: Icon(
                                _attackDirection == AttackDirection.left
                                    ? Icons.west
                                    : Icons.east,
                                size: 48,
                                color: HavColors.ink,
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          SegmentedButton<AttackDirection>(
                            expandedInsets: EdgeInsets.zero,
                            segments: [
                              for (final direction in AttackDirection.values)
                                ButtonSegment(
                                  value: direction,
                                  icon: Icon(
                                    direction == AttackDirection.left
                                        ? Icons.arrow_back_rounded
                                        : Icons.arrow_forward_rounded,
                                  ),
                                  label: Text(direction.label),
                                ),
                            ],
                            selected: {_attackDirection},
                            onSelectionChanged: _processing
                                ? null
                                : (selection) => setState(
                                    () => _attackDirection = selection.first,
                                  ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  const StaggerItem(
                    index: 7,
                    child: SectionHeader('Split Babak'),
                  ),
                  StaggerItem(
                    index: 8,
                    child: HavCard(
                      child: SliderTheme(
                        data: SliderTheme.of(context).copyWith(
                          activeTrackColor: HavColors.sage,
                          inactiveTrackColor: HavColors.border,
                          thumbColor: HavColors.ink,
                          overlayColor: HavColors.sage.withValues(alpha: 0.2),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Geser untuk mengatur akhir Babak 1 dan mulai Babak 2. '
                              'Area jeda tidak dihitung dalam work rate.',
                              style: theme.textTheme.bodySmall,
                            ),
                            const SizedBox(height: 8),
                            RangeSlider(
                              values: _splits,
                              max: _totalDuration,
                              labels: RangeLabels(
                                fmtDuration(_splits.start),
                                fmtDuration(_splits.end),
                              ),
                              onChanged: (v) => setState(() {
                                _splits = RangeValues(
                                  v.start.clamp(0, _totalDuration),
                                  v.end.clamp(v.start, _totalDuration),
                                );
                              }),
                            ),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Flexible(
                                  child: Text(
                                    'Babak 1: 0:00 – ${fmtDuration(_splits.start)}',
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      fontFeatures: const [
                                        ui.FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    'Babak 2 mulai ${fmtDuration(_splits.end)}',
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      fontFeatures: const [
                                        ui.FontFeature.tabularFigures(),
                                      ],
                                    ),
                                    textAlign: TextAlign.right,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  Text(
                    'Jeda ${fmtDuration(_splits.end - _splits.start)} · Aktif ${fmtDuration(_totalDuration - _splits.end + _splits.start)}',
                  ),
                  TextButton.icon(
                    onPressed: _manualSplit,
                    icon: const Icon(Icons.edit_outlined),
                    label: const Text('Atur waktu manual'),
                  ),
                ],
                if (_step == 3 && _preview != null) ...[
                  Text(_title.text, style: theme.textTheme.titleLarge),
                  if (_scoreFor.text.isNotEmpty ||
                      _scoreAgainst.text.isNotEmpty)
                    Text(
                      '${_intOf(_scoreFor)} – ${_intOf(_scoreAgainst)}',
                      style: theme.textTheme.headlineMedium,
                    ),
                  const SizedBox(height: 12),
                  _PreviewCard(processed: _preview!),
                  if (_venue == null)
                    const HavNoticeBanner(
                      message: 'Pilih lapangan di tahap detail atau kalibrasi setelah menyimpan.',
                    ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _manualSplit() async {
    var start = _splits.start.round(), end = _splits.end.round();
    final form = GlobalKey<FormState>();
    final result = await showDialog<RangeValues>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Waktu sejak mulai'),
        content: Form(
          key: form,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final first in [true, false])
                  TextFormField(
                    initialValue: '${first ? start : end}',
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: first
                          ? 'Akhir babak 1 (detik)'
                          : 'Mulai babak 2 (detik)',
                    ),
                    onChanged: (v) {
                      if (first) {
                        start = int.tryParse(v) ?? -1;
                      } else {
                        end = int.tryParse(v) ?? -1;
                      }
                    },
                    validator: (_) =>
                        start < 0 || end < start || end > _totalDuration
                        ? 'Urutkan waktu antara 0 dan ${_totalDuration.floor()}'
                        : null,
                  ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              if (form.currentState!.validate()) {
                Navigator.pop(
                  context,
                  RangeValues(start.toDouble(), end.toDouble()),
                );
              }
            },
            child: const Text('Terapkan'),
          ),
        ],
      ),
    );
    if (mounted && result != null) setState(() => _splits = result);
  }
}

class _PreviewCard extends StatelessWidget {
  final ProcessedImport processed;

  const _PreviewCard({required this.processed});

  @override
  Widget build(BuildContext context) {
    final m = processed.metrics;
    final hasVenue = processed.venue != null;
    final projection = hasVenue
        ? VenueCorners.fromVenue(processed.venue!).homography
        : null;
    final pitch = projection == null
        ? null
        : buildPitchDisplay(
            interpolateTrackForDisplay(processed.points),
            projection,
          ).during(processed.splits, PitchPeriod.all);
    return Column(
      children: [
        HavHeroCard(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: HavUnitNumberDark(
                      value: (m.totalDistanceM / 1000).toStringAsFixed(2),
                      unit: 'km',
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: HavHeroPill(
                      icon: hasVenue
                          ? Icons.stadium_rounded
                          : Icons.location_off_rounded,
                      label: hasVenue ? processed.venue!.name : 'Tanpa venue',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const HavHeroDivider(),
              const SizedBox(height: 12),
              HavHeroStatRow(
                stats: [
                  HavHeroStat(
                    label: 'Top Speed',
                    value: fmtSpeedKmh(m.topSpeedKmh),
                  ),
                  HavHeroStat(label: 'Work Rate', value: fmtMpm(m.workRateMpm)),
                  HavHeroStat(label: 'Sprint', value: '${m.sprintCount}x'),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        if (pitch != null && pitch.insidePoints.isNotEmpty)
          AspectRatio(
            aspectRatio: defaultPitchAspectRatio,
            child: CustomPaint(
              painter: PitchDisplayMode.heatmap.painter(pitch),
            ),
          )
        else if (hasVenue)
          const HavNoticeBanner(
            message: 'Tidak ada titik GPS di dalam lapangan ini.',
          ),
        const SizedBox(height: 12),
        HavStripCard(
          metrics: [
            HavStripMetric(
              icon: Icons.timer_rounded,
              label: 'Durasi Aktif',
              value: fmtDuration(m.activeDurationSec),
            ),
            HavStripMetric(
              icon: Icons.favorite_rounded,
              label: 'Avg HR',
              value: m.avgHr == null ? '-' : '${m.avgHr!.round()} bpm',
            ),
          ],
        ),
      ],
    );
  }
}

class HavUnitNumberDark extends StatelessWidget {
  final String value;
  final String unit;

  const HavUnitNumberDark({super.key, required this.value, required this.unit});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Text(
          value,
          style: const TextStyle(
            fontFamily: 'Plus Jakarta Sans',
            fontSize: 28,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.6,
            color: HavColors.background,
            fontFeatures: [ui.FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(width: 5),
        Text(
          unit,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: HavColors.background.withValues(alpha: 0.72),
          ),
        ),
      ],
    );
  }
}
