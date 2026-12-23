import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gal/gal.dart';
import 'package:geolocator/geolocator.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/palette.dart';
import '../../data/local/database.dart';
import '../../data/local/match_store.dart';
import '../../domain/models/match_metrics.dart';
import '../../domain/services/pitch_display.dart';
import '../../domain/services/pitch_calibrator.dart';
import '../../providers.dart';
import 'pitch_painters.dart';

const _canvasSize = Size(1080, 1920);
const _sage = HavColors.sage;
const _muted = Color(0xFFA8B5AD);
const _pitchCardRect = Rect.fromLTRB(64, 1160, 468, 1740);
const _pitchPlotBounds = Rect.fromLTRB(92, 1236, 440, 1712);

class MatchRecapExportScreen extends ConsumerStatefulWidget {
  final Match match;
  final MatchMetrics? metrics;
  final TrackCache? cache;
  final Venue? venue;

  const MatchRecapExportScreen({
    super.key,
    required this.match,
    required this.metrics,
    required this.cache,
    required this.venue,
  });

  @override
  ConsumerState<MatchRecapExportScreen> createState() =>
      _MatchRecapExportScreenState();
}

class _MatchRecapExportScreenState
    extends ConsumerState<MatchRecapExportScreen> {
  final _titleController = TextEditingController(text: 'MATCH\nRECAP');
  bool _vignette = true;
  bool _withPhoto = false;
  bool _saving = false;
  PitchDisplayMode _pitchMode = PitchDisplayMode.heatmap;
  ui.Image? _photo;

  @override
  void dispose() {
    _titleController.dispose();
    _photo?.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    try {
      final files = await FilePicker.pickFiles(type: FileType.image);
      if (files.isEmpty || !mounted) return;
      final bytes = await files.single.readAsBytes();
      final codec = await ui.instantiateImageCodec(bytes);
      final ui.Image image;
      try {
        image = (await codec.getNextFrame()).image;
      } finally {
        codec.dispose();
      }
      if (!mounted) {
        image.dispose();
        return;
      }
      setState(() {
        _photo?.dispose();
        _photo = image;
        _withPhoto = true;
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Foto tidak dapat dibaca. Pilih gambar lain.'),
        ),
      );
    }
  }

  MatchRecapPainter _painter(PitchDisplayData? pitch) {
    final hasMatchData =
        widget.metrics != null ||
        widget.cache != null ||
        widget.match.totalDistanceM > 0 ||
        widget.match.topSpeedKmh > 0 ||
        widget.match.sprintCount > 0 ||
        widget.match.avgHr != null;
    final dimensions = PitchCalibrator.dimensionsForVenue(widget.venue);
    final aspectRatio = dimensions == null
        ? defaultPitchAspectRatio
        : dimensions.lengthM / dimensions.widthM;
    return MatchRecapPainter(
      title: _titleController.text,
      startDateLabel: DateFormat(
        'dd-MMM HH:mm',
        'en_US',
      ).format(widget.match.playedAt.toLocal()),
      vignette: _vignette,
      photo: _withPhoto ? _photo : null,
      durationMinutes: widget.match.durationSec / 60,
      distanceKm: hasMatchData
          ? (widget.metrics?.totalDistanceM ?? widget.match.totalDistanceM) /
                1000
          : 8.4,
      topSpeed: hasMatchData
          ? (widget.metrics?.topSpeedKmh ?? widget.match.topSpeedKmh)
          : 28.6,
      avgHr: hasMatchData
          ? widget.metrics?.avgHr ?? widget.match.avgHr?.toDouble()
          : 158,
      sprints: hasMatchData
          ? (widget.metrics?.sprintCount ?? widget.match.sprintCount)
          : 24,
      pitch: pitch,
      pitchMode: _pitchMode,
      pitchAspectRatio: aspectRatio,
    );
  }

  Future<Uint8List> _renderPng(MatchRecapPainter painter) async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    painter.paint(canvas, _canvasSize);
    final picture = recorder.endRecording();
    final image = await picture.toImage(1080, 1920);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    picture.dispose();
    if (data == null) throw StateError('Gagal membuat data PNG.');
    return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  }

  Future<void> _savePng(MatchRecapPainter painter) async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      final png = await _renderPng(painter);
      await Gal.putImageBytes(png, name: 'havfc-match-recap');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Match Recap PNG tersimpan di galeri.')),
      );
    } on GalException catch (error) {
      if (!mounted) return;
      final denied = error.type == GalExceptionType.permissionDenied;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            denied
                ? 'Izin galeri ditolak. Aktifkan di Pengaturan untuk menyimpan PNG.'
                : 'Gagal menyimpan PNG: ${error.type.message}',
          ),
          action: denied
              ? SnackBarAction(
                  label: 'Pengaturan',
                  onPressed: Geolocator.openAppSettings,
                )
              : null,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Gagal menyimpan PNG: $error')));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cache = widget.cache;
    final venue = widget.venue;
    final pitch = cache == null || venue == null
        ? null
        : ref.watch(pitchDisplayProvider((cache: cache, venue: venue)));
    final painter = _painter(pitch);
    return Scaffold(
      appBar: AppBar(title: const Text('Match Recap')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: [
            TextField(
              controller: _titleController,
              maxLines: 2,
              minLines: 1,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(
                labelText: 'Judul overlay',
                hintText: 'MATCH\nRECAP',
                prefixIcon: Icon(Icons.title_rounded),
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 8),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: const Text('Shading vignette'),
              subtitle: const Text('Gradasi gelap di bagian atas dan bawah'),
              value: _vignette,
              onChanged: (value) => setState(() => _vignette = value),
            ),
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(
                  value: false,
                  icon: Icon(Icons.layers_outlined),
                  label: Text('Transparent PNG'),
                ),
                ButtonSegment(
                  value: true,
                  icon: Icon(Icons.image_outlined),
                  label: Text('With Photo'),
                ),
              ],
              selected: {_withPhoto},
              onSelectionChanged: (selection) async {
                final usePhoto = selection.first;
                if (!usePhoto) {
                  setState(() => _withPhoto = false);
                } else if (_photo == null) {
                  await _pickPhoto();
                } else {
                  setState(() => _withPhoto = true);
                }
              },
            ),
            if (_withPhoto) ...[
              const SizedBox(height: 6),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: _pickPhoto,
                  icon: const Icon(Icons.photo_library_outlined),
                  label: Text(_photo == null ? 'Pilih foto' : 'Ganti foto'),
                ),
              ),
            ],
            const SizedBox(height: 12),
            PitchModeSelector(
              mode: _pitchMode,
              onChanged: _saving
                  ? null
                  : (mode) => setState(() => _pitchMode = mode),
            ),
            if (pitch == null)
              const Text(
                'Data lapangan tidak tersedia. Periksa kalibrasi venue.',
              )
            else if (pitch.insidePoints.isEmpty)
              const Text('Tidak ada titik di dalam batas lapangan.'),
            const SizedBox(height: 12),
            Center(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final height = math.min(
                    500.0,
                    MediaQuery.sizeOf(context).height * 0.48,
                  );
                  return SizedBox(
                    width: height * 9 / 16,
                    height: height,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          if (!_withPhoto)
                            const CustomPaint(painter: _CheckerboardPainter()),
                          CustomPaint(painter: painter),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: _saving ? null : () => _savePng(painter),
              icon: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.download_rounded),
              label: Text(_saving ? 'Menyimpan PNG…' : 'Save PNG to Gallery'),
            ),
            const SizedBox(height: 8),
            Text(
              'PNG • 1080 × 1920 px • ${_withPhoto ? 'dengan foto' : 'alpha transparan'}',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _CheckerboardPainter extends CustomPainter {
  const _CheckerboardPainter();

  @override
  void paint(Canvas canvas, Size size) {
    const cell = 18.0;
    final paint = Paint();
    for (var y = 0; y < size.height; y += cell.toInt()) {
      for (var x = 0; x < size.width; x += cell.toInt()) {
        paint.color = ((x ~/ cell.toInt() + y ~/ cell.toInt()).isEven)
            ? const Color(0xFFE5E8E5)
            : const Color(0xFFBFC6C1);
        canvas.drawRect(
          Rect.fromLTWH(x.toDouble(), y.toDouble(), cell, cell),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_CheckerboardPainter oldDelegate) => false;
}

class MatchRecapPainter extends CustomPainter {
  final String title;
  final String startDateLabel;
  final bool vignette;
  final ui.Image? photo;
  final double durationMinutes;
  final double distanceKm;
  final double topSpeed;
  final double? avgHr;
  final int sprints;
  final PitchDisplayData? pitch;
  final PitchDisplayMode pitchMode;
  final double pitchAspectRatio;

  const MatchRecapPainter({
    required this.title,
    required this.startDateLabel,
    required this.vignette,
    required this.photo,
    required this.durationMinutes,
    required this.distanceKm,
    required this.topSpeed,
    required this.avgHr,
    required this.sprints,
    required this.pitch,
    required this.pitchMode,
    required this.pitchAspectRatio,
  });

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(
      size.width / _canvasSize.width,
      size.height / _canvasSize.height,
    );
    if (photo != null) _drawPhoto(canvas, photo!);
    if (vignette) _drawVignette(canvas);
    _drawHeading(canvas);
    _drawPitchCard(canvas);
    _drawStats(canvas);
    canvas.restore();
  }

  void _drawPhoto(Canvas canvas, ui.Image image) {
    final source = Rect.fromLTWH(
      0,
      0,
      image.width.toDouble(),
      image.height.toDouble(),
    );
    final scale = math.max(1080 / image.width, 1920 / image.height);
    final width = image.width * scale;
    final height = image.height * scale;
    final destination = Rect.fromLTWH(
      (1080 - width) / 2,
      (1920 - height) / 2,
      width,
      height,
    );
    canvas.drawImageRect(image, source, destination, Paint());
  }

  void _drawVignette(Canvas canvas) {
    canvas.drawRect(
      const Rect.fromLTWH(0, 0, 1080, 680),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xCC080E16), Color(0x00080E16)],
          stops: [0, 1],
        ).createShader(const Rect.fromLTWH(0, 0, 1080, 680)),
    );
    canvas.drawRect(
      const Rect.fromLTWH(0, 1056, 1080, 864),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x00080E16), Color(0xE6080E16)],
        ).createShader(const Rect.fromLTWH(0, 1056, 1080, 864)),
    );
  }

  void _drawHeading(Canvas canvas) {
    final lines = title
        .toUpperCase()
        .split(RegExp(r'\s*\n\s*|\s+'))
        .where((line) => line.isNotEmpty)
        .take(3)
        .toList();
    for (var i = 0; i < lines.length; i++) {
      _text(
        canvas,
        lines[i],
        const Offset(66, 156),
        size: 126,
        weight: FontWeight.w800,
        line: i,
      );
    }
    _text(
      canvas,
      startDateLabel,
      const Offset(68, 418),
      size: 34,
      weight: FontWeight.w600,
      color: _muted,
    );

    final pill = RRect.fromRectAndRadius(
      const Rect.fromLTWH(64, 488, 440, 68),
      const Radius.circular(999),
    );
    canvas.drawRRect(pill, Paint()..color = const Color(0xA61E302A));
    canvas.drawRRect(
      pill,
      Paint()
        ..color = _sage.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    canvas.drawCircle(const Offset(94, 522), 8, Paint()..color = _sage);
    _text(
      canvas,
      '${durationMinutes.round()} MIN  •  FULL TIME',
      const Offset(118, 502),
      size: 25,
      weight: FontWeight.w700,
    );
  }

  static Rect pitchFieldRect(double pitchAspectRatio) {
    final fitted = applyBoxFit(
      BoxFit.contain,
      Size(1, pitchAspectRatio),
      _pitchPlotBounds.size,
    ).destination;
    return Alignment.center.inscribe(fitted, _pitchPlotBounds);
  }

  void _drawPitchCard(Canvas canvas) {
    final cardBottom = pitch == null ? 1310.0 : _pitchCardRect.bottom;
    final card = RRect.fromRectAndRadius(
      Rect.fromLTRB(
        _pitchCardRect.left,
        _pitchCardRect.top,
        _pitchCardRect.right,
        cardBottom,
      ),
      const Radius.circular(28),
    );
    canvas.drawRRect(card, Paint()..color = const Color(0x8C141E1C));
    canvas.drawRRect(
      card,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.2)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    final headerPainter = _textPainter(
      pitchMode.label.toUpperCase(),
      size: 24,
      weight: FontWeight.w700,
      maxWidth: 300,
      letterSpacing: 1.2,
    );
    const headerTop = 1188.0;
    canvas.drawCircle(
      Offset(98, headerTop + headerPainter.height / 2),
      7.5,
      Paint()..color = _sage,
    );
    headerPainter.paint(canvas, const Offset(120, headerTop));

    final data = pitch;
    if (data == null) {
      _text(
        canvas,
        'Data lapangan tidak tersedia',
        const Offset(96, 1254),
        size: 20,
        color: _muted,
      );
      return;
    }
    final field = pitchFieldRect(pitchAspectRatio);
    final fieldClip = RRect.fromRectAndRadius(field, const Radius.circular(10));
    canvas.save();
    canvas.clipRRect(fieldClip);
    canvas.translate(field.left, field.bottom);
    canvas.rotate(-math.pi / 2);
    pitchMode.painter(data).paint(canvas, Size(field.height, field.width));
    canvas.restore();
    canvas.drawRRect(
      fieldClip,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.28)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  void _drawStats(Canvas canvas) {
    const left = 504.0;
    const right = 1016.0;
    const top = 1160.0;
    const gridTop = 1184.0;
    const bottom = 1740.0;
    const midX = (left + right) / 2;
    const midY = (gridTop + bottom) / 2;

    _drawDecoration(canvas, left, right, top);
    final divider = Paint()
      ..color = Colors.white.withValues(alpha: 0.2)
      ..strokeWidth = 2;
    canvas.drawLine(
      const Offset(midX, gridTop + 16),
      const Offset(midX, bottom - 16),
      divider,
    );
    canvas.drawLine(
      const Offset(left, midY),
      const Offset(right, midY),
      divider,
    );

    _drawMetric(
      canvas,
      const Rect.fromLTRB(left, gridTop, midX - 18, midY),
      distanceKm.toStringAsFixed(1),
      'KM',
      'DISTANCE',
    );
    _drawMetric(
      canvas,
      const Rect.fromLTRB(midX + 22, gridTop, right, midY),
      topSpeed.toStringAsFixed(1),
      'KM/H',
      'TOP SPEED',
    );
    _drawMetric(
      canvas,
      const Rect.fromLTRB(left, midY, midX - 18, bottom),
      avgHr?.round().toString() ?? '—',
      'BPM',
      'AVG HR',
    );
    _drawMetric(
      canvas,
      const Rect.fromLTRB(midX + 22, midY, right, bottom),
      '$sprints',
      '',
      'SPRINTS',
    );
  }

  void _drawDecoration(Canvas canvas, double left, double right, double y) {
    final stroke = Paint()
      ..color = Colors.white.withValues(alpha: 0.34)
      ..strokeWidth = 2;
    canvas.drawLine(Offset(left + 54, y), Offset(right, y), stroke);
    canvas.drawLine(Offset(left + 8, y - 10), Offset(left + 24, y + 6), stroke);
    canvas.drawLine(
      Offset(left + 24, y + 6),
      Offset(left + 40, y - 10),
      stroke,
    );
    canvas.drawLine(
      Offset(left + 45, y - 20),
      Offset(left + 55, y - 20),
      stroke,
    );
    canvas.drawLine(
      Offset(left + 55, y - 20),
      Offset(left + 55, y - 10),
      stroke,
    );
    final dot = Paint()..color = Colors.white.withValues(alpha: 0.22);
    for (var row = 0; row < 3; row++) {
      for (var col = 0; col < 12; col++) {
        canvas.drawCircle(
          Offset(right - 154 + col * 11, y - 38 + row * 10),
          2,
          dot,
        );
      }
    }
  }

  void _drawMetric(
    Canvas canvas,
    Rect cell,
    String value,
    String unit,
    String label,
  ) {
    var valueFontSize = 104.0;
    TextPainter valuePainter = _textPainter(
      value,
      size: valueFontSize,
      weight: FontWeight.w800,
      maxWidth: double.infinity,
      letterSpacing: -3,
      tabularFigures: true,
    );
    while (valuePainter.width > cell.width && valueFontSize > 48.0) {
      valueFontSize -= 4.0;
      valuePainter = _textPainter(
        value,
        size: valueFontSize,
        weight: FontWeight.w800,
        maxWidth: double.infinity,
        letterSpacing: valueFontSize >= 80 ? -3 : -1.5,
        tabularFigures: true,
      );
    }
    if (valuePainter.width > cell.width) {
      valuePainter.layout(maxWidth: cell.width);
    }

    final labelPainter = TextPainter(
      text: TextSpan(
        style: const TextStyle(
          fontFamily: 'Plus Jakarta Sans',
          fontSize: 25,
          fontWeight: FontWeight.w600,
          height: 1.1,
          color: _muted,
          letterSpacing: 1.0,
        ),
        children: [
          TextSpan(text: label),
          if (unit.isNotEmpty)
            TextSpan(
              text: '  $unit',
              style: const TextStyle(
                color: _sage,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.6,
              ),
            ),
        ],
      ),
      textDirection: ui.TextDirection.ltr,
      maxLines: 1,
      ellipsis: '…',
    )..layout(maxWidth: cell.width);

    const gap = 18.0;
    final blockHeight = valuePainter.height + gap + labelPainter.height;
    final startY = cell.top + (cell.height - blockHeight) / 2;

    valuePainter.paint(canvas, Offset(cell.left, startY));
    labelPainter.paint(
      canvas,
      Offset(cell.left, startY + valuePainter.height + gap),
    );
  }

  void _text(
    Canvas canvas,
    String text,
    Offset offset, {
    required double size,
    FontWeight weight = FontWeight.w500,
    Color color = Colors.white,
    int line = 0,
  }) {
    final painter = _textPainter(
      text,
      size: size,
      weight: weight,
      maxWidth: 900,
      color: color,
    );
    painter.paint(canvas, Offset(offset.dx, offset.dy + line * 125));
  }

  TextPainter _textPainter(
    String text, {
    required double size,
    required FontWeight weight,
    required double maxWidth,
    Color color = Colors.white,
    double? letterSpacing,
    bool tabularFigures = false,
  }) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: 'Plus Jakarta Sans',
          fontSize: size,
          fontWeight: weight,
          height: 1,
          color: color,
          letterSpacing: letterSpacing ?? (size >= 100 ? -2 : 0),
          fontFeatures: tabularFigures
              ? const [ui.FontFeature.tabularFigures()]
              : null,
        ),
      ),
      textDirection: ui.TextDirection.ltr,
      maxLines: 1,
      ellipsis: '…',
    )..layout(maxWidth: maxWidth);
    return painter;
  }

  @override
  bool shouldRepaint(MatchRecapPainter oldDelegate) =>
      oldDelegate.title != title ||
      oldDelegate.startDateLabel != startDateLabel ||
      oldDelegate.vignette != vignette ||
      oldDelegate.photo != photo ||
      oldDelegate.durationMinutes != durationMinutes ||
      oldDelegate.distanceKm != distanceKm ||
      oldDelegate.topSpeed != topSpeed ||
      oldDelegate.avgHr != avgHr ||
      oldDelegate.sprints != sprints ||
      oldDelegate.pitch != pitch ||
      oldDelegate.pitchMode != pitchMode ||
      oldDelegate.pitchAspectRatio != pitchAspectRatio;
}
