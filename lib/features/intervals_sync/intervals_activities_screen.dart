import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/palette.dart';
import '../../core/theme/widgets.dart';
import '../../providers.dart';

String intervalsErrorMessage(IntervalsSyncError error) => switch (error) {
  IntervalsSyncError.invalidKey =>
    'API Key tidak valid atau ditolak Intervals.icu. Periksa kembali key Anda.',
  IntervalsSyncError.networkFailed =>
    'Gagal terhubung ke Intervals.icu. Periksa koneksi internet dan coba lagi.',
  IntervalsSyncError.rateLimited => 'Terlalu banyak permintaan ke Intervals.icu. Tunggu beberapa menit lalu coba lagi.',
  IntervalsSyncError.emptyFile =>
    'File aktivitas dari Intervals.icu tidak berisi data .FIT yang valid.',
  IntervalsSyncError.parseFailed =>
    'Sebagian data aktivitas Intervals.icu gagal dibaca.',
  IntervalsSyncError.browserUnavailable =>
    'Browser tidak tersedia untuk membuka Intervals.icu.',
};

class ProfileIntervalsCard extends ConsumerWidget {
  const ProfileIntervalsCard({super.key});

  Future<void> _showConnectSheet(BuildContext context, WidgetRef ref) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: HavColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => const _ConnectIntervalsSheet(),
    );
  }

  Future<void> _confirmDisconnect(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: const Text('Putuskan Intervals.icu?'),
        content: const Text(
          'API Key Intervals.icu akan dihapus dari perangkat ini. '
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
      await ref.read(intervalsSyncProvider.notifier).disconnect();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final state = ref.watch(intervalsSyncProvider);
    final busy =
        state.status == IntervalsSyncStatus.loadingList ||
        state.status == IntervalsSyncStatus.importing;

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
                          ? 'Intervals.icu terhubung'
                          : 'Huawei & jam lain (Intervals.icu)',
                      style: theme.textTheme.titleSmall,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      state.hasApiKey
                          ? 'Tarik file .FIT (GPS + HR) dari Huawei, Coros, Suunto, Polar, dll.'
                          : 'Gratis via Intervals.icu API Key untuk tarik aktivitas Huawei Health & jam lain.',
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
              label: const Text('Hubungkan Intervals.icu'),
            )
          else ...[
            FilledButton.icon(
              style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
              onPressed: busy
                  ? null
                  : () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const IntervalsActivitiesScreen(),
                      ),
                    ),
              icon: const Icon(Icons.download_rounded),
              label: const Text('Pilih & Import Aktivitas'),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              style: OutlinedButton.styleFrom(minimumSize: const Size(48, 48)),
              onPressed: busy ? null : () => _confirmDisconnect(context, ref),
              child: const Text('Putuskan Intervals.icu'),
            ),
          ],
        ],
      ),
    );
  }
}

class _ConnectIntervalsSheet extends ConsumerStatefulWidget {
  const _ConnectIntervalsSheet();

  @override
  ConsumerState<_ConnectIntervalsSheet> createState() =>
      _ConnectIntervalsSheetState();
}

class _ConnectIntervalsSheetState
    extends ConsumerState<_ConnectIntervalsSheet> {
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
        .read(intervalsSyncProvider.notifier)
        .connect(_controller.text);
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop();
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => const IntervalsActivitiesScreen(),
        ),
      );
      return;
    }
    final err = ref.read(intervalsSyncProvider).error;
    setState(() {
      _submitting = false;
      _error = err != null
          ? intervalsErrorMessage(err)
          : 'Gagal menghubungkan ke Intervals.icu.';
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
            Text('Hubungkan Intervals.icu', style: theme.textTheme.titleMedium),
            const SizedBox(height: 6),
            Text(
              '1. Di Intervals.icu (gratis), buka Settings > Connections lalu '
              'hubungkan Huawei Health (atau jam lain).\n'
              '2. Di aplikasi Huawei Health, pastikan 3rd Party Services > '
              'Health Service Kit aktif.\n'
              '3. Salin API Key dari Settings > Developer Settings dan tempel '
              'di bawah. Key hanya disimpan lokal di perangkat ini.',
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
                labelText: 'Intervals.icu API Key',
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
                        .read(intervalsSyncProvider.notifier)
                        .openIntervalsSettingsPage(),
              icon: const Icon(Icons.open_in_new_rounded, size: 18),
              label: const Text('Buka Intervals.icu'),
            ),
          ],
        ),
      ),
    );
  }
}

class IntervalsActivitiesScreen extends ConsumerStatefulWidget {
  const IntervalsActivitiesScreen({super.key});

  @override
  ConsumerState<IntervalsActivitiesScreen> createState() =>
      _IntervalsActivitiesScreenState();
}

class _IntervalsActivitiesScreenState
    extends ConsumerState<IntervalsActivitiesScreen> {
  static final _dateFormat = DateFormat('dd MMM yyyy, HH:mm');

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(() {
      if (!mounted) return;
      final state = ref.read(intervalsSyncProvider);
      if (state.hasApiKey &&
          state.activities.isEmpty &&
          state.status != IntervalsSyncStatus.loadingList) {
        ref.read(intervalsSyncProvider.notifier).refreshActivities();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final state = ref.watch(intervalsSyncProvider);
    final notifier = ref.read(intervalsSyncProvider.notifier);
    final isLoading = state.status == IntervalsSyncStatus.loadingList;
    final isImporting = state.status == IntervalsSyncStatus.importing;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Aktivitas Intervals.icu'),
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
                  message: intervalsErrorMessage(err),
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
    IntervalsSyncState state,
    IntervalsSyncNotifier notifier,
  ) {
    if (state.status == IntervalsSyncStatus.loadingList &&
        state.activities.isEmpty) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 12),
            Text('Memuat daftar aktivitas 90 hari terakhir…'),
          ],
        ),
      );
    }

    if (state.status == IntervalsSyncStatus.error && state.activities.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              HavNoticeBanner(
                message: state.error != null
                    ? intervalsErrorMessage(state.error!)
                    : 'Gagal memuat aktivitas Intervals.icu.',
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
                'Belum ada aktivitas ditemukan di rentang ini.',
                style: theme.textTheme.titleSmall,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              if (state.hasMore) ...[
                FilledButton(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(48, 48),
                  ),
                  onPressed: () => notifier.loadMore(),
                  child: const Text('Muat 90 hari sebelumnya'),
                ),
                const SizedBox(height: 8),
              ],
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
              onPressed: state.status == IntervalsSyncStatus.loadingList
                  ? null
                  : () => notifier.loadMore(),
              child: state.status == IntervalsSyncStatus.loadingList
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Muat 90 hari sebelumnya'),
            );
          }
          final activity = state.activities[index];
          final selected = state.selectedIds.contains(activity.activityId);
          return _IntervalsActivityTile(
            activity: activity,
            selected: selected,
            dateLabel: _dateFormat.format(activity.startTimeUtc.toLocal()),
            onToggle:
                !activity.selectable ||
                    state.status == IntervalsSyncStatus.importing
                ? null
                : () => notifier.toggleSelection(activity.activityId),
          );
        },
      ),
    );
  }

  Widget _buildBottomBar(
    ThemeData theme,
    IntervalsSyncState state,
    IntervalsSyncNotifier notifier,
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

class _IntervalsActivityTile extends StatelessWidget {
  const _IntervalsActivityTile({
    required this.activity,
    required this.selected,
    required this.dateLabel,
    required this.onToggle,
  });

  final IntervalsActivitySummary activity;
  final bool selected;
  final String dateLabel;
  final VoidCallback? onToggle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final durationMin = (activity.durationSec / 60).round();
    final distKm = (activity.distanceM / 1000).toStringAsFixed(2);
    final hrText = activity.avgHr != null ? ' • ${activity.avgHr} bpm' : '';
    final sourceSuffix = activity.sourceLabel != null
        ? ' • ${activity.sourceLabel}'
        : '';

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
                        _StatusPill(
                          label: 'Sudah diimport',
                          background: HavColors.sage.withValues(alpha: 0.22),
                          foreground: HavColors.positiveInk,
                        ),
                      ] else if (activity.apiRestricted) ...[
                        const SizedBox(width: 8),
                        _StatusPill(
                          label: 'Diblokir Strava',
                          background: HavColors.border,
                          foreground: HavColors.inkSecondary,
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '$dateLabel • ${activity.sportType}$sourceSuffix',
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

class _StatusPill extends StatelessWidget {
  const _StatusPill({
    required this.label,
    required this.background,
    required this.foreground,
  });

  final String label;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: foreground,
        ),
      ),
    );
  }
}
