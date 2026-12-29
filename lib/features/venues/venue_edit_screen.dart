import 'dart:ui' as ui;

import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/defaults.dart';
import '../../core/constants/palette.dart';
import '../../core/theme/widgets.dart';
import '../../data/local/database.dart';
import '../../domain/services/pitch_calibrator.dart';
import '../../providers.dart';

const _cornerLabels = ['TL', 'TR', 'BR', 'BL'];
const _cornerHints = ['Kiri atas', 'Kanan atas', 'Kanan bawah', 'Kiri bawah'];

class VenueEditScreen extends ConsumerStatefulWidget {
  final Venue? venue;

  const VenueEditScreen({super.key, this.venue});

  @override
  ConsumerState<VenueEditScreen> createState() => _VenueEditScreenState();
}

class _VenueEditScreenState extends ConsumerState<VenueEditScreen> {
  late final TextEditingController _name;
  late PitchFormat _format;
  final _accuracy = <int, double>{};
  int? _activeCorner;
  late List<TextEditingController> _lat;
  late List<TextEditingController> _lon;
  bool _saving = false;
  int? _locatingCorner;
  bool _locationDeniedForever = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final v = widget.venue;
    _name = TextEditingController(text: v?.name ?? '');
    _format = pitchFormatFromCode(v?.format);
    List<List<double>> corners = const [];
    if (v != null) {
      try {
        corners = VenueCorners.fromVenue(v).corners;
      } catch (_) {
        corners = const [];
      }
    }
    _lat = List.generate(
      4,
      (i) => TextEditingController(
        text: corners.length > i ? corners[i][0].toString() : '',
      ),
    );
    _lon = List.generate(
      4,
      (i) => TextEditingController(
        text: corners.length > i ? corners[i][1].toString() : '',
      ),
    );
  }

  @override
  void dispose() {
    _name.dispose();
    for (final c in _lat) {
      c.dispose();
    }
    for (final c in _lon) {
      c.dispose();
    }
    super.dispose();
  }

  List<LatLng>? _parsedCorners() {
    final pts = <LatLng>[];
    for (var i = 0; i < 4; i++) {
      final lat = double.tryParse(_lat[i].text.trim().replaceAll(',', '.'));
      final lon = double.tryParse(_lon[i].text.trim().replaceAll(',', '.'));
      if (lat == null || lon == null) return null;
      if (lat.abs() > 90 || lon.abs() > 180) return null;
      pts.add(LatLng(lat, lon));
    }
    return pts;
  }

  Future<void> _save() async {
    final pts = _parsedCorners();
    if (_name.text.trim().isEmpty) {
      setState(() => _error = 'Nama venue wajib diisi.');
      return;
    }
    if (pts == null) {
      setState(
        () => _error = 'Isi 4 koordinat sudut (lat, lon) dengan angka valid.',
      );
      return;
    }
    final corners = [
      for (final p in pts) [p.latitude, p.longitude],
    ];
    final venueCorners = VenueCorners(corners);
    if (venueCorners.homography == null) {
      setState(
        () => _error =
            '4 sudut harus membentuk segiempat cembung yang tidak segaris.',
      );
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final dimensions = venueCorners.dimensionsM;
      await ref
          .read(repositoryProvider)
          .saveVenue(
            id: widget.venue?.id,
            name: _name.text.trim(),
            format: _format.code,
            lengthM: dimensions.lengthM,
            widthM: dimensions.widthM,
            corners: venueCorners,
          );
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = 'Gagal menyimpan: $e';
        });
      }
    }
  }

  Future<void> _captureLocation(int index) async {
    setState(() {
      _locatingCorner = index;
      _locationDeniedForever = false;
    });
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        throw StateError('Aktifkan layanan lokasi/GPS pada perangkat.');
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied) {
        throw StateError('Izin lokasi belum diberikan.');
      }
      if (permission == LocationPermission.deniedForever) {
        if (mounted) setState(() => _locationDeniedForever = true);
        throw StateError('Izin lokasi ditolak permanen. Ubah di Pengaturan.');
      }
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.best,
        ),
      );
      if (!mounted) return;
      _accuracy[index] = position.accuracy;
      _lat[index].text = position.latitude.toStringAsFixed(7);
      _lon[index].text = position.longitude.toStringAsFixed(7);
      setState(() => _error = null);
    } catch (e) {
      if (mounted) {
        setState(() => _error = e.toString().replaceFirst('Bad state: ', ''));
      }
    } finally {
      if (mounted) setState(() => _locatingCorner = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ready = [
      for (var i = 0; i < 4; i++)
        double.tryParse(_lat[i].text.replaceAll(',', '.')) != null &&
            double.tryParse(_lon[i].text.replaceAll(',', '.')) != null,
    ];
    final corners = _parsedCorners();
    final dimensions = corners == null
        ? null
        : VenueCorners([
            for (final point in corners) [point.latitude, point.longitude],
          ]).dimensionsM;
    final isEdit = widget.venue != null;

    return Scaffold(
      appBar: AppBar(title: Text(isEdit ? 'Edit Venue' : 'Tambah Venue')),
      body: SafeArea(
        child: HavPageBody(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              const StaggerItem(
                index: 0,
                child: SectionHeader('Informasi Lapangan'),
              ),
              StaggerItem(
                index: 1,
                child: HavCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextField(
                        controller: _name,
                        decoration: const InputDecoration(
                          labelText: 'Nama lapangan (mis. Lapangan Merdeka)',
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Format lapangan',
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final f in PitchFormat.values)
                            _FormatOptionPill(
                              format: f,
                              selected: _format == f,
                              onTap: () => setState(() => _format = f),
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Ukuran venue diambil dari 4 titik GPS, bukan dari format ini.',
                        style: theme.textTheme.bodySmall,
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          const Icon(
                            Icons.straighten_rounded,
                            size: 14,
                            color: HavColors.inkSecondary,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            corners == null
                                ? 'Dimensi aktual dihitung dari koordinat sudut'
                                : 'Dimensi aktual: ${dimensions!.lengthM.toStringAsFixed(1)} × ${dimensions.widthM.toStringAsFixed(1)} m',
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontFeatures: const [
                                ui.FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 22),
              StaggerItem(
                index: 2,
                child: SectionHeader(
                  'Kalibrasi 4 Sudut',
                  trailing: HavCountPill(
                    '${ready.where((v) => v).length}/4 titik',
                  ),
                ),
              ),
              StaggerItem(
                index: 3,
                child: HavCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Isi koordinat GPS tiap sudut (urutan TL, TR, BR, BL — bisa disalin dari Google Maps dengan menekan lama titik).',
                        style: theme.textTheme.bodySmall,
                      ),
                      const SizedBox(height: 14),
                      Container(
                        decoration: BoxDecoration(
                          color: HavColors.sage.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          children: [
                            for (final row in const [
                              [0, 1],
                              [3, 2],
                            ])
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  for (final i in row)
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 8,
                                      ),
                                      child: CircleAvatar(
                                        backgroundColor:
                                            (_locatingCorner ??
                                                    _activeCorner) ==
                                                i
                                            ? HavColors.ink
                                            : ready[i]
                                            ? HavColors.positiveInk
                                            : HavColors.surface,
                                        foregroundColor:
                                            (_locatingCorner ??
                                                        _activeCorner) ==
                                                    i ||
                                                ready[i]
                                            ? HavColors.surface
                                            : HavColors.ink,
                                        child: Text('${i + 1}'),
                                      ),
                                    ),
                                ],
                              ),
                          ],
                        ),
                      ),
                      for (var i = 0; i < 4; i++) ...[
                        if (_accuracy[i] != null)
                          Text('Akurasi GPS ±${_accuracy[i]!.round()} m'),
                        if (i > 0) const Divider(height: 24),
                        Row(
                          children: [
                            Container(
                              width: 26,
                              height: 26,
                              alignment: Alignment.center,
                              decoration: const BoxDecoration(
                                color: HavColors.ink,
                                shape: BoxShape.circle,
                              ),
                              child: Text(
                                _cornerLabels[i],
                                style: const TextStyle(
                                  fontFamily: 'Plus Jakarta Sans',
                                  color: HavColors.background,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Sudut ${_cornerHints[i]}',
                                style: theme.textTheme.titleSmall,
                              ),
                            ),
                            IconButton(
                              tooltip:
                                  'Ambil lokasi GPS sekarang untuk ${_cornerLabels[i]}',
                              onPressed: _locatingCorner == null
                                  ? () => _captureLocation(i)
                                  : null,
                              icon: _locatingCorner == i
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(Icons.my_location_rounded),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _lat[i],
                                onTap: () => setState(() => _activeCorner = i),
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: true,
                                      signed: true,
                                    ),
                                decoration: const InputDecoration(
                                  labelText: 'Latitude',
                                ),
                                onChanged: (_) => setState(() {}),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: TextField(
                                controller: _lon[i],
                                onTap: () => setState(() => _activeCorner = i),
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: true,
                                      signed: true,
                                    ),
                                decoration: const InputDecoration(
                                  labelText: 'Longitude',
                                ),
                                onChanged: (_) => setState(() {}),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              if (corners != null) ...[
                const SizedBox(height: 22),
                const StaggerItem(
                  index: 4,
                  child: SectionHeader('Pratinjau Peta Satelit'),
                ),
                StaggerItem(
                  index: 5,
                  child: HavCard(
                    padding: EdgeInsets.zero,
                    child: SizedBox(
                      height: 240,
                      child: Stack(
                        children: [
                          FlutterMap(
                            key: ValueKey(
                              corners
                                  .map(
                                    (c) =>
                                        '${c.latitude.toStringAsFixed(5)},${c.longitude.toStringAsFixed(5)}',
                                  )
                                  .join('|'),
                            ),
                            options: MapOptions(
                              initialCenter: LatLng(
                                corners.fold<double>(
                                      0,
                                      (a, c) => a + c.latitude,
                                    ) /
                                    4,
                                corners.fold<double>(
                                      0,
                                      (a, c) => a + c.longitude,
                                    ) /
                                    4,
                              ),
                              initialZoom: 17,
                            ),
                            children: [
                              TileLayer(
                                urlTemplate: Defaults.satelliteTileUrl,
                                userAgentPackageName: 'com.havlabs.havfc',
                              ),
                              PolygonLayer(
                                polygons: [
                                  Polygon(
                                    points: corners,
                                    color: HavColors.sage.withValues(
                                      alpha: 0.18,
                                    ),
                                    borderColor: HavColors.background,
                                    borderStrokeWidth: 2,
                                  ),
                                ],
                              ),
                              MarkerLayer(
                                markers: [
                                  for (var i = 0; i < 4; i++)
                                    Marker(
                                      point: corners[i],
                                      width: 32,
                                      height: 32,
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
                          const Positioned(
                            right: 8,
                            bottom: 6,
                            child: Text(
                              '© Google — citra satelit',
                              style: TextStyle(
                                fontSize: 9,
                                color: Colors.white,
                                shadows: [
                                  Shadow(color: Colors.black, blurRadius: 3),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
              if (_error != null) ...[
                const SizedBox(height: 14),
                HavNoticeBanner(message: _error!, isError: true),
                if (_locationDeniedForever) ...[
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(48, 48),
                    ),
                    onPressed: Geolocator.openAppSettings,
                    icon: const Icon(Icons.settings_rounded, size: 18),
                    label: const Text('Buka Pengaturan'),
                  ),
                ],
              ],
              const SizedBox(height: 22),
              StaggerItem(
                index: 6,
                child: BouncyTap(
                  pressedScale: 0.97,
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _saving ? null : _save,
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
                      label: Text(_saving ? 'Menyimpan…' : 'Simpan Venue'),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FormatOptionPill extends StatelessWidget {
  final PitchFormat format;
  final bool selected;
  final VoidCallback onTap;

  const _FormatOptionPill({
    required this.format,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? HavColors.ink : HavColors.background,
        shape: StadiumBorder(
          side: BorderSide(color: selected ? HavColors.ink : HavColors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            child: Text(
              format.label,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                color: selected ? HavColors.background : HavColors.inkSecondary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
