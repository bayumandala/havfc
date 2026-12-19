import 'package:material_ui/material_ui.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../core/constants/defaults.dart';
import '../../core/constants/palette.dart';
import '../../core/theme/widgets.dart';
import '../../data/local/database.dart';
import '../../domain/services/pitch_calibrator.dart';
import '../../providers.dart';

const _cornerLabels = ['TL', 'TR', 'BR', 'BL'];

class VenueEditScreen extends ConsumerStatefulWidget {
  final Venue? venue;

  const VenueEditScreen({super.key, this.venue});

  @override
  ConsumerState<VenueEditScreen> createState() => _VenueEditScreenState();
}

class _VenueEditScreenState extends ConsumerState<VenueEditScreen> {
  late final TextEditingController _name;
  late PitchFormat _format;
  late List<TextEditingController> _lat;
  late List<TextEditingController> _lon;
  bool _saving = false;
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
          text: corners.length > i ? corners[i][0].toString() : ''),
    );
    _lon = List.generate(
      4,
      (i) => TextEditingController(
          text: corners.length > i ? corners[i][1].toString() : ''),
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
      setState(() =>
          _error = 'Isi 4 koordinat sudut (lat, lon) dengan angka valid.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final corners = [
        for (final p in pts) [p.latitude, p.longitude],
      ];
      await ref.read(repositoryProvider).saveVenue(
            id: widget.venue?.id,
            name: _name.text.trim(),
            format: _format.code,
            lengthM: _format.lengthM,
            widthM: _format.widthM,
            corners: VenueCorners(corners),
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final corners = _parsedCorners();

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.venue == null ? 'Tambah Venue' : 'Edit Venue'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          HavCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: _name,
                  decoration: const InputDecoration(
                      labelText: 'Nama lapangan (mis. Lapangan Merdeka)'),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<PitchFormat>(
                  initialValue: _format,
                  decoration: const InputDecoration(labelText: 'Format lapangan'),
                  items: [
                    for (final f in PitchFormat.values)
                      DropdownMenuItem(value: f, child: Text(f.label)),
                  ],
                  onChanged: (f) {
                    if (f != null) setState(() => _format = f);
                  },
                ),
                const SizedBox(height: 6),
                Text(
                  'Dimensi: ${_format.lengthM.round()} × ${_format.widthM.round()} m',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const SectionHeader('Kalibrasi 4 Sudut Lapangan'),
          HavCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Isi koordinat GPS tiap sudut (urutan TL, TR, BR, BL — bisa disalin dari Google Maps dengan menekan lama titik).',
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                for (var i = 0; i < 4; i++) ...[
                  Text('Sudut ${_cornerLabels[i]}',
                      style: theme.textTheme.titleSmall),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _lat[i],
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true, signed: true),
                          decoration:
                              const InputDecoration(labelText: 'Latitude'),
                          onChanged: (_) => setState(() {}),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: _lon[i],
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true, signed: true),
                          decoration:
                              const InputDecoration(labelText: 'Longitude'),
                          onChanged: (_) => setState(() {}),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                ],
              ],
            ),
          ),
          if (corners != null) ...[
            const SizedBox(height: 16),
            const SectionHeader('Pratinjau Peta (Satelit)'),
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: SizedBox(
                height: 240,
                child: Stack(
                  children: [
                    FlutterMap(
                      key: ValueKey(corners
                          .map((c) =>
                              '${c.latitude.toStringAsFixed(5)},${c.longitude.toStringAsFixed(5)}')
                          .join('|')),
                      options: MapOptions(
                        initialCenter: LatLng(
                          corners.fold<double>(0, (a, c) => a + c.latitude) / 4,
                          corners.fold<double>(0, (a, c) => a + c.longitude) / 4,
                        ),
                        initialZoom: 17,
                      ),
                      children: [
                        TileLayer(
                          urlTemplate: Defaults.satelliteTileUrl,
                          userAgentPackageName: 'com.havlabs.havfc',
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
                                        color: HavColors.background, width: 2),
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    _cornerLabels[i],
                                    style: const TextStyle(
                                      color: HavColors.background,
                                      fontSize: 9,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                    const Positioned(
                      right: 6,
                      bottom: 4,
                      child: Text(
                        '© Google — citra satelit',
                        style: TextStyle(
                            fontSize: 9, color: Colors.white70),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!,
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: HavColors.heatPeak)),
          ],
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: const Icon(Icons.check),
              label: const Text('Simpan Venue'),
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}
