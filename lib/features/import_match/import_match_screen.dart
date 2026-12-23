import 'dart:typed_data';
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
  bool _processing = false;
  String? _error;
  ProcessedImport? _processed;
  late RangeValues _splits;
  double _totalDuration = 1;
  AttackDirection _attackDirection = AttackDirection.right;

  final _title = TextEditingController(text: 'Fun Football');
  final _position = TextEditingController();
  final _scoreFor = TextEditingController(text: '0');
  final _scoreAgainst = TextEditingController(text: '0');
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

  int _intOf(TextEditingController c) => int.tryParse(c.text.trim()) ?? 0;
  double? _ratingOf(TextEditingController c) {
    final text = c.text.trim().replaceAll(',', '.');
    if (text.isEmpty) return null;
    return double.tryParse(text)?.clamp(1, 10).toDouble();
  }

  Future<void> _pickFile() async {
    setState(() => _error = null);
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

    setState(() => _processing = true);
    try {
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
          () => _error = e.toString().replaceFirst('FormatException: ', ''),
        );
      }
    } finally {
      if (mounted) setState(() => _processing = false);
    }
  }

  Future<void> _save() async {
    final p = _processed;
    if (p == null) return;
    setState(() => _processing = true);
    try {
      final settings = ref.read(settingsProvider);
      final split = SplitConfig(
        firstHalfEndSec: _splits.start,
        secondHalfStartSec: _splits.end,
      );
      final metrics = AnalyticsEngine.compute(
        p.points,
        split,
        config: settings.analytics,
      );
      final updated = ProcessedImport(
        fileName: p.fileName,
        bytes: p.bytes,
        startTime: p.startTime,
        points: p.points,
        venue: p.venue,
        metrics: metrics,
        splits: split,
        lapBoundaries: p.lapBoundaries,
        totalDurationSec: p.totalDurationSec,
        sourceFormat: p.sourceFormat,
      );
      final repo = ref.read(repositoryProvider);
      final pipeline = MatchPipeline(repo);
      final userId = repo.activeUserId;
      await pipeline.save(
        updated,
        MatchFormData(
          title: _title.text.trim().isEmpty ? 'Match' : _title.text.trim(),
          position: _position.text.trim(),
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
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        setState(() {
          _processing = false;
          _error = 'Gagal menyimpan: $e';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = _processed;
    return Scaffold(
      appBar: AppBar(title: const Text('Import Match')),
      body: SafeArea(
        child: HavPageBody(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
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
                                  'Sumber Telemetri',
                                  style: theme.textTheme.titleMedium,
                                ),
                                Text(
                                  'File .FIT Garmin Forerunner 55 atau .GPX.',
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
                      if (_error != null) ...[
                        const SizedBox(height: 12),
                        HavNoticeBanner(message: _error!, isError: true),
                      ],
                    ],
                  ),
                ),
              ),
              if (_processing) ...[
                const SizedBox(height: 28),
                const Center(
                  child: CircularProgressIndicator(color: HavColors.ink),
                ),
                const SizedBox(height: 10),
                Center(
                  child: Text(
                    'Memproses data di background…',
                    style: theme.textTheme.bodySmall,
                  ),
                ),
              ],
              if (p != null) ...[
                const SizedBox(height: 22),
                const StaggerItem(
                  index: 1,
                  child: SectionHeader('Hasil Analisis'),
                ),
                StaggerItem(index: 2, child: _PreviewCard(processed: p)),
                const SizedBox(height: 22),
                StaggerItem(
                  index: 3,
                  child: SectionHeader(
                    'Metadata Pertandingan',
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
                          fmtDate(p.startTime),
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontFeatures: const [
                              ui.FontFeature.tabularFigures(),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _title,
                          decoration: const InputDecoration(
                            labelText: 'Judul match',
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
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _scoreFor,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                  labelText: 'Skor tim',
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: TextField(
                                controller: _scoreAgainst,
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
                StaggerItem(
                  index: 9,
                  child: SizedBox(
                    width: double.infinity,
                    child: BouncyTap(
                      pressedScale: 0.97,
                      child: FilledButton.icon(
                        onPressed: _processing ? null : _save,
                        icon: const Icon(Icons.check_rounded),
                        label: const Text('Simpan Match'),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _PreviewCard extends StatelessWidget {
  final ProcessedImport processed;

  const _PreviewCard({required this.processed});

  @override
  Widget build(BuildContext context) {
    final m = processed.metrics;
    final hasVenue = processed.venue != null;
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
