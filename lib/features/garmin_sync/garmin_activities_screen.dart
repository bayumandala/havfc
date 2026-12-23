import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/palette.dart';
import '../../core/theme/widgets.dart';
import '../../providers.dart';

String garminErrorMessage(GarminSyncError error) => switch (error) {
  GarminSyncError.invalidKey =>
    'API Key tidak valid atau ditolak Garmin. Periksa kembali key Anda.',
  GarminSyncError.networkFailed =>
    'Gagal terhubung ke Garmin. Periksa koneksi internet dan coba lagi.',
  GarminSyncError.rateLimited => 'Terlalu banyak permintaan ke Garmin. Tunggu beberapa menit lalu coba lagi.',
  GarminSyncError.emptyArchive =>
    'File aktivitas dari Garmin tidak berisi data .FIT yang valid.',
  GarminSyncError.parseFailed => 'Sebagian data aktivitas Garmin gagal dibaca.',
  GarminSyncError.browserUnavailable =>
    'Browser tidak tersedia untuk membuka Garmin Connect Web.',
};

class ProfileGarminCard extends ConsumerWidget {
  const ProfileGarminCard({super.key});

  Future<void> _showConnectSheet(BuildContext context, WidgetRef ref) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: HavColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => const _ConnectGarminSheet(),
    );
  }

  Future<void> _confirmDisconnect(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: const Text('Putuskan Garmin Connect?'),
        content: const Text(
          'Personal API Key akan dihapus dari perangkat ini. '
          'Match yang sudah diimport tetap tersimpan.',
        ),
        actions: [
          TextButton(
            style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Putuskan'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await ref.read(garminSyncProvider.notifier).disconnect();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final state = ref.watch(garminSyncProvider);
    final busy =
        state.status == GarminSyncStatus.loadingList ||
        state.status == GarminSyncStatus.importing;

    return HavCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const HavIconBadge(
                icon: Icons.watch_rounded,
                size: 36,
                iconSize: 18,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      state.hasApiKey
                          ? 'Garmin terhubung'
                          : 'Hubungkan Garmin pribadi',
                      style: theme.textTheme.titleSmall,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      state.hasApiKey
                          ? 'Tarik file .FIT langsung dengan Personal API Key.'
                          : 'Masukkan Garmin Personal API Key untuk memilih aktivitas.',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (!state.hasApiKey)
            FilledButton.icon(
              style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
              onPressed: busy ? null : () => _showConnectSheet(context, ref),
              icon: const Icon(Icons.key_rounded),
              label: const Text('Hubungkan Garmin'),
            )
          else ...[
            FilledButton.icon(
              style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
              onPressed: busy
                  ? null
                  : () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const GarminActivitiesScreen(),
                      ),
                    ),
              icon: const Icon(Icons.download_rounded),
              label: const Text('Pilih & Import Aktivitas'),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              style: OutlinedButton.styleFrom(minimumSize: const Size(48, 48)),
              onPressed: busy ? null : () => _confirmDisconnect(context, ref),
              child: const Text('Putuskan Garmin'),
            ),
          ],
        ],
      ),
    );
  }
}

class _ConnectGarminSheet extends ConsumerStatefulWidget {
  const _ConnectGarminSheet();

  @override
  ConsumerState<_ConnectGarminSheet> createState() =>
      _ConnectGarminSheetState();
}

class _ConnectGarminSheetState extends ConsumerState<_ConnectGarminSheet> {
  final _controller = TextEditingController();
  bool _obscure = true;
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    final ok = await ref
        .read(garminSyncProvider.notifier)
        .connect(_controller.text);
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop();
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const GarminActivitiesScreen()),
      );
      return;
    }
    final err = ref.read(garminSyncProvider).error;
    setState(() {
      _submitting = false;
      _error = err != null
          ? garminErrorMessage(err)
          : 'Gagal menghubungkan ke Garmin.';
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + bottomInset),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Hubungkan Garmin Connect',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 6),
            Text(
              'Buat Personal API Key di Garmin Connect Web (Account Settings > '
              'Personal API Key), lalu tempel di bawah ini. Key hanya disimpan '
              'lokal di perangkat ini.',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _controller,
              obscureText: _obscure,
              autocorrect: false,
              enableSuggestions: false,
              enabled: !_submitting,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _submit(),
              decoration: InputDecoration(
                labelText: 'Garmin Personal API Key',
                border: const OutlineInputBorder(),
                suffixIcon: IconButton(
                  tooltip: _obscure ? 'Tampilkan key' : 'Sembunyikan key',
                  constraints: const BoxConstraints(
                    minWidth: 48,
                    minHeight: 48,
                  ),
                  onPressed: () => setState(() => _obscure = !_obscure),
                  icon: Icon(
                    _obscure
                        ? Icons.visibility_rounded
                        : Icons.visibility_off_rounded,
                  ),
                ),
              ),
            ),
            if (_error case final message?) ...[
              const SizedBox(height: 12),
              HavNoticeBanner(message: message, isError: true),
            ],
            const SizedBox(height: 16),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
              onPressed: _submitting ? null : _submit,
              child: _submitting
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Simpan & Hubungkan'),
            ),
            const SizedBox(height: 8),
            TextButton.icon(
              style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
              onPressed: _submitting
                  ? null
                  : () => ref
                        .read(garminSyncProvider.notifier)
                        .openGarminKeyPage(),
              icon: const Icon(Icons.open_in_new_rounded, size: 18),
              label: const Text('Buka Garmin Connect Web'),
            ),
          ],
        ),
      ),
    );
  }
}

class GarminActivitiesScreen extends ConsumerStatefulWidget {
  const GarminActivitiesScreen({super.key});

  @override
  ConsumerState<GarminActivitiesScreen> createState() =>
      _GarminActivitiesScreenState();
}

class _GarminActivitiesScreenState
    extends ConsumerState<GarminActivitiesScreen> {
  static final _dateFormat = DateFormat('dd MMM yyyy, HH:mm');

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(() {
      if (!mounted) return;
      final state = ref.read(garminSyncProvider);
      if (state.hasApiKey &&
          state.activities.isEmpty &&
          state.status != GarminSyncStatus.loadingList) {
        ref.read(garminSyncProvider.notifier).refreshActivities();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final state = ref.watch(garminSyncProvider);
    final notifier = ref.read(garminSyncProvider.notifier);
    final isLoading = state.status == GarminSyncStatus.loadingList;
    final isImporting = state.status == GarminSyncStatus.importing;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Aktivitas Garmin'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            onPressed: isLoading || isImporting
                ? null
                : () => notifier.refreshActivities(),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            if (isImporting)
              LinearProgressIndicator(
                value: state.importTotal > 0
                    ? state.importDone / state.importTotal
                    : null,
                color: HavColors.sage,
                backgroundColor: HavColors.border,
              ),
            if (state.lastImportedCount != null ||
                state.lastFailedCount != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: HavNoticeBanner(
                  message: _importSummaryText(
                    state.lastImportedCount ?? 0,
                    state.lastFailedCount ?? 0,
                  ),
                  isError:
                      (state.lastImportedCount ?? 0) == 0 &&
                      (state.lastFailedCount ?? 0) > 0,
                ),
              ),
            if (state.error case final err? when state.activities.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: HavNoticeBanner(
                  message: garminErrorMessage(err),
                  isError: true,
                ),
              ),
            Expanded(child: _buildBody(theme, state, notifier)),
            _buildBottomBar(theme, state, notifier, isLoading, isImporting),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(
    ThemeData theme,
    GarminSyncState state,
    GarminSyncNotifier notifier,
  ) {
    if (state.status == GarminSyncStatus.loadingList &&
        state.activities.isEmpty) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 12),
            Text('Memuat daftar aktivitas Garmin…'),
          ],
        ),
      );
    }

    if (state.status == GarminSyncStatus.error && state.activities.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              HavNoticeBanner(
                message: state.error != null
                    ? garminErrorMessage(state.error!)
                    : 'Gagal memuat aktivitas Garmin.',
                isError: true,
              ),
              const SizedBox(height: 16),
              FilledButton(
                style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
                onPressed: () => notifier.refreshActivities(),
                child: const Text('Coba lagi'),
              ),
            ],
          ),
        ),
      );
    }

    if (state.activities.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Belum ada aktivitas Garmin ditemukan.',
                style: theme.textTheme.titleSmall,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(48, 48),
                ),
                onPressed: () => notifier.refreshActivities(),
                child: const Text('Muat ulang'),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => notifier.refreshActivities(),
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
        itemCount: state.activities.length + (state.hasMore ? 1 : 0),
        separatorBuilder: (_, _) => const SizedBox(height: 8),
        itemBuilder: (context, index) {
          if (index == state.activities.length) {
            return OutlinedButton(
              style: OutlinedButton.styleFrom(minimumSize: const Size(48, 48)),
              onPressed: state.status == GarminSyncStatus.loadingList
                  ? null
                  : () => notifier.loadMore(),
              child: state.status == GarminSyncStatus.loadingList
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Muat lebih banyak'),
            );
          }
          final activity = state.activities[index];
          final selected = state.selectedIds.contains(activity.activityId);
          return _GarminActivityTile(
            activity: activity,
            selected: selected,
            dateLabel: _dateFormat.format(activity.startTimeUtc.toLocal()),
            onToggle:
                activity.alreadyImported ||
                    state.status == GarminSyncStatus.importing
                ? null
                : () => notifier.toggleSelection(activity.activityId),
          );
        },
      ),
    );
  }

  Widget _buildBottomBar(
    ThemeData theme,
    GarminSyncState state,
    GarminSyncNotifier notifier,
    bool isLoading,
    bool isImporting,
  ) {
    final count = state.selectedIds.length;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: const BoxDecoration(
        color: HavColors.surface,
        border: Border(top: BorderSide(color: HavColors.border)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              isImporting
                  ? 'Mengimpor ${state.importDone}/${state.importTotal}…'
                  : count == 0
                  ? 'Pilih aktivitas untuk diimport'
                  : '$count aktivitas dipilih',
              style: theme.textTheme.bodySmall,
            ),
          ),
          const SizedBox(width: 12),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(120, 48)),
            onPressed: count == 0 || isLoading || isImporting
                ? null
                : () => notifier.importSelected(),
            child: Text(count == 0 ? 'Import' : 'Import ($count)'),
          ),
        ],
      ),
    );
  }

  String _importSummaryText(int imported, int failed) {
    if (failed == 0) {
      return '$imported aktivitas berhasil diimport ke Havfc.';
    }
    if (imported == 0) {
      return '$failed aktivitas gagal diimport. Coba lagi.';
    }
    return '$imported berhasil diimport, $failed gagal.';
  }
}

class _GarminActivityTile extends StatelessWidget {
  const _GarminActivityTile({
    required this.activity,
    required this.selected,
    required this.dateLabel,
    required this.onToggle,
  });

  final GarminActivitySummary activity;
  final bool selected;
  final String dateLabel;
  final VoidCallback? onToggle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final durationMin = (activity.durationSec / 60).round();
    final distKm = (activity.distanceM / 1000).toStringAsFixed(2);
    final hrText = activity.avgHr != null ? ' • ${activity.avgHr} bpm' : '';

    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onToggle,
      child: Container(
        constraints: const BoxConstraints(minHeight: 64),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: selected
              ? HavColors.sage.withValues(alpha: 0.14)
              : HavColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? HavColors.sage : HavColors.border,
          ),
        ),
        child: Row(
          children: [
            Checkbox(
              value: activity.alreadyImported || selected,
              onChanged: onToggle == null ? null : (_) => onToggle!(),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          activity.name,
                          style: theme.textTheme.titleSmall,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (activity.alreadyImported) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: HavColors.sage.withValues(alpha: 0.22),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: const Text(
                            'Sudah diimport',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: HavColors.positiveInk,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '$dateLabel • ${activity.sportType}',
                    style: theme.textTheme.bodySmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '$durationMin mnt • $distKm km$hrText',
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontFeatures: const [ui.FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
