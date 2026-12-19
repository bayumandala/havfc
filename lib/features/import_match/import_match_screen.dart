import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/palette.dart';
import '../../core/theme/widgets.dart';
import '../../core/utils/format.dart';
import '../../data/repository.dart';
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
    setState(() {
      _error = null;
    });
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
        _totalDuration =
            processed.totalDurationSec > 0 ? processed.totalDurationSec : 1;
        _splits = RangeValues(
          processed.splits.firstHalfEndSec.clamp(0, _totalDuration),
          processed.splits.secondHalfStartSec.clamp(0, _totalDuration),
        );
      });
    } catch (e) {
      if (mounted) setState(() => _error = e.toString().replaceFirst('FormatException: ', ''));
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
      final pipeline = MatchPipeline(ref.read(repositoryProvider));
      final userId = ref.read(supabaseProvider)?.userId ?? 'local';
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
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          HavCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Sumber Telemetri', style: theme.textTheme.titleMedium),
                const SizedBox(height: 6),
                Text(
                  'File .FIT dari Garmin Forerunner 55 (utama) atau .GPX sebagai fallback.',
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _processing ? null : _pickFile,
                    icon: const Icon(Icons.upload_file),
                    label: Text(p == null
                        ? 'Pilih file .FIT / .GPX'
                        : 'Ganti file (${p.fileName})'),
                  ),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 10),
                  Text(_error!,
                      style: theme.textTheme.bodySmall
                          ?.copyWith(color: HavColors.heatPeak)),
                ],
              ],
            ),
          ),
          if (_processing) ...[
            const SizedBox(height: 24),
            const Center(child: CircularProgressIndicator()),
            const SizedBox(height: 8),
            Center(
              child: Text('Memproses data di background…',
                  style: theme.textTheme.bodySmall),
            ),
          ],
          if (p != null) ...[
            const SizedBox(height: 16),
            _PreviewCard(processed: p),
            const SizedBox(height: 16),
            HavCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text('Metadata Pertandingan',
                            style: theme.textTheme.titleMedium),
                      ),
                      Text('${p.sourceFormat.toUpperCase()} • ${fmtDate(p.startTime)}',
                          style: theme.textTheme.labelSmall),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _title,
                    decoration: const InputDecoration(labelText: 'Judul match'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _position,
                    decoration: const InputDecoration(
                        labelText: 'Posisi bermain (mis. CM, RW, CB)'),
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
                          decoration:
                              const InputDecoration(labelText: 'Skor lawan'),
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
                        decimal: true),
                    decoration: const InputDecoration(
                        labelText: 'Rating pribadi (1–10, opsional)'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _notes,
                    maxLines: 2,
                    decoration:
                        const InputDecoration(labelText: 'Catatan evaluasi'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            HavCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Split Babak', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 4),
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
                      Text('Babak 1: 0:00 – ${fmtDuration(_splits.start)}',
                          style: theme.textTheme.bodySmall),
                      Text(
                          'Babak 2 mulai ${fmtDuration(_splits.end)}',
                          style: theme.textTheme.bodySmall),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _processing ? null : _save,
                icon: const Icon(Icons.check),
                label: const Text('Simpan Match'),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ],
      ),
    );
  }
}

class _PreviewCard extends StatelessWidget {
  final ProcessedImport processed;

  const _PreviewCard({required this.processed});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final m = processed.metrics;
    return HavCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('Hasil Analisis', style: theme.textTheme.titleMedium),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: HavColors.sage.withValues(alpha: 0.22),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  processed.venue != null
                      ? 'Venue: ${processed.venue!.name}'
                      : 'Venue belum terdeteksi',
                  style: theme.textTheme.labelSmall
                      ?.copyWith(color: HavColors.ink),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _stat(theme, 'Jarak', fmtKm(m.totalDistanceM)),
              _stat(theme, 'Top Speed', fmtSpeedKmh(m.topSpeedKmh)),
              _stat(theme, 'Sprint', '${m.sprintCount}x'),
              _stat(theme, 'Work Rate', fmtMpm(m.workRateMpm)),
              _stat(theme, 'Durasi Aktif', fmtDuration(m.activeDurationSec)),
              if (m.avgHr != null)
                _stat(theme, 'Avg HR', '${m.avgHr!.round()} bpm'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _stat(ThemeData theme, String label, String value) {
    return SizedBox(
      width: 120,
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
