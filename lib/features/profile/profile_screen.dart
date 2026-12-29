import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/palette.dart';
import '../../core/theme/widgets.dart';
import '../../domain/models/account_state.dart';
import '../../providers.dart';
import 'journal.dart';
import '../app_update/app_update_widgets.dart';
import '../garmin_sync/garmin_activities_screen.dart';
import '../intervals_sync/intervals_activities_screen.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  bool _accountBusy = false;
  String? _accountError;

  Future<void> _runAccountAction(
    Future<void> Function() action, {
    required String errorMessage,
  }) async {
    if (_accountBusy) return;
    setState(() {
      _accountBusy = true;
      _accountError = null;
    });
    try {
      await action();
    } on AccountFailure catch (error) {
      if (mounted) setState(() => _accountError = _failureMessage(error.code));
    } catch (_) {
      if (mounted) setState(() => _accountError = errorMessage);
    } finally {
      if (mounted) setState(() => _accountBusy = false);
    }
  }

  Future<void> _signOut(String userId) async {
    final account = ref.read(accountProvider.notifier);
    var pending = await account.pendingChanges();
    if (!mounted || ref.read(accountProvider).value?.userId != userId) return;
    if (pending == 0) {
      try {
        await account.signOut(discardPending: false);
        return;
      } on AccountFailure catch (error) {
        if (error.code != AccountFailureCode.pendingChanges) rethrow;
        pending = await account.pendingChanges();
        if (!mounted || ref.read(accountProvider).value?.userId != userId) {
          return;
        }
        if (pending == 0) rethrow;
      }
    }

    if (!mounted) return;
    final discard = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: const Text('Buang perubahan dan keluar?'),
        content: Text(
          '$pending perubahan belum tersinkron. Jika keluar sekarang, '
          'perubahan itu akan hilang dari perangkat ini.',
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
            child: const Text('Buang dan keluar'),
          ),
        ],
      ),
    );
    if (discard == true &&
        mounted &&
        ref.read(accountProvider).value?.userId == userId) {
      await account.signOut(discardPending: true);
    }
  }

  String _failureMessage(AccountFailureCode code) => switch (code) {
    AccountFailureCode.unavailable => 'Login Google belum tersedia.',
    AccountFailureCode.authentication =>
      'Gagal masuk dengan Google. Coba lagi.',
    AccountFailureCode.pendingChanges =>
      'Masih ada perubahan yang belum tersinkron. Coba keluar lagi.',
    AccountFailureCode.logout => 'Gagal keluar. Coba lagi.',
  };

  Future<void> _signIn() => _runAccountAction(
    () => ref.read(accountProvider.notifier).signInWithGoogle(),
    errorMessage: 'Gagal masuk dengan Google. Coba lagi.',
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final settings = ref.watch(settingsProvider);
    final accountState = ref.watch(accountProvider);
    final syncState = ref.watch(syncControllerProvider);
    final matches = ref.watch(matchesProvider).value ?? const [];
    final peak = matches.fold<double>(
      0,
      (v, m) => m.topSpeedKmh > v ? m.topSpeedKmh : v,
    );
    final totalDistKm =
        matches.fold<double>(0, (a, m) => a + m.totalDistanceM) / 1000;
    final account = accountState.value;
    final isSignedIn = account?.isSignedIn ?? false;
    final displayName = account?.displayName ?? 'Pemain Havfc';

    return Scaffold(
      appBar: AppBar(title: const Text('Profil')),
      body: SafeArea(
        child: HavPageBody(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              StaggerItem(
                index: 0,
                child: HavHeroCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 56,
                            height: 56,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: HavColors.background,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: HavColors.sage.withValues(alpha: 0.7),
                                width: 2,
                              ),
                            ),
                            child: CircleAvatar(
                              backgroundColor: HavColors.background,
                              foregroundImage: account?.avatarUrl == null
                                  ? null
                                  : NetworkImage(account!.avatarUrl!),
                              child: Image.asset(
                                'assets/images/logo_mark.png',
                                height: 34,
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  [
                                    displayName,
                                    if (matches.isNotEmpty &&
                                        matches.first.position.isNotEmpty)
                                      matches.first.position,
                                  ].join(' · '),
                                  style: const TextStyle(
                                    fontFamily: 'Plus Jakarta Sans',
                                    fontSize: 20,
                                    fontWeight: FontWeight.w700,
                                    color: HavColors.background,
                                    letterSpacing: -0.3,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  isSignedIn
                                      ? (account?.email ?? 'Terhubung ke cloud')
                                      : 'Tersimpan di perangkat',
                                  style: TextStyle(
                                    fontFamily: 'Inter',
                                    fontSize: 12,
                                    color: HavColors.background.withValues(
                                      alpha: 0.74,
                                    ),
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          HavHeroPill(
                            icon: isSignedIn
                                ? Icons.cloud_done_rounded
                                : Icons.cloud_off_rounded,
                            label: isSignedIn ? 'Google' : 'Lokal',
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      const HavHeroDivider(),
                      const SizedBox(height: 12),
                      HavHeroStatRow(
                        stats: [
                          HavHeroStat(
                            label: 'Laga',
                            value: '${matches.length}',
                          ),
                          HavHeroStat(
                            label: 'Top Speed',
                            value: '${peak.toStringAsFixed(1)} km/h',
                          ),
                          HavHeroStat(
                            label: 'Total Jarak',
                            value: '${totalDistKm.toStringAsFixed(1)} km',
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              if (matches.isNotEmpty)
                PlayerJournal(
                  key: ValueKey(matches.first.userId),
                  matches: matches,
                ),
              SwitchListTile.adaptive(
                title: const Text('Mode charcoal'),
                secondary: const Icon(Icons.dark_mode_outlined),
                value: ref.watch(journalProvider).dark,
                onChanged: ref.read(journalProvider.notifier).setDark,
              ),
              const StaggerItem(index: 1, child: SectionHeader('Akun')),
              StaggerItem(
                index: 2,
                child: HavCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      accountState.when(
                        skipLoadingOnRefresh: false,
                        loading: () => const _ProfileProgress('Memuat akun…'),
                        error: (error, _) => Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            HavNoticeBanner(
                              message: error is AccountFailure
                                  ? _failureMessage(error.code)
                                  : 'Status akun gagal dimuat.',
                              isError: true,
                            ),
                            const SizedBox(height: 12),
                            OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(48, 48),
                              ),
                              onPressed: _accountBusy
                                  ? null
                                  : error is AccountFailure &&
                                        error.code ==
                                            AccountFailureCode.authentication
                                  ? _signIn
                                  : () {
                                      setState(() => _accountError = null);
                                      ref.invalidate(accountProvider);
                                    },
                              child: const Text('Coba lagi'),
                            ),
                          ],
                        ),
                        data: (account) {
                          if (account.isSignedIn) {
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  'Keluar akan menghapus salinan data akun '
                                  'dari perangkat ini.',
                                  style: theme.textTheme.bodySmall,
                                ),
                                const SizedBox(height: 12),
                                OutlinedButton(
                                  style: OutlinedButton.styleFrom(
                                    minimumSize: const Size(48, 48),
                                  ),
                                  onPressed: _accountBusy || syncState.isLoading
                                      ? null
                                      : () => _runAccountAction(
                                          () => _signOut(account.userId),
                                          errorMessage:
                                              'Gagal keluar. Coba lagi.',
                                        ),
                                  child: const Text('Keluar'),
                                ),
                              ],
                            );
                          }
                          if (!account.googleAvailable) {
                            return Text(
                              'Data tersimpan di perangkat ini. Login Google '
                              'tidak tersedia.',
                              style: theme.textTheme.bodySmall,
                            );
                          }
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                'Masuk dengan Google untuk menyinkronkan data '
                                'pertandingan dan venue lintas perangkat.',
                                style: theme.textTheme.bodySmall,
                              ),
                              const SizedBox(height: 12),
                              FilledButton(
                                style: FilledButton.styleFrom(
                                  minimumSize: const Size(48, 48),
                                ),
                                onPressed: _accountBusy ? null : _signIn,
                                child: const Text('Masuk dengan Google'),
                              ),
                            ],
                          );
                        },
                      ),
                      if (_accountBusy && !accountState.isLoading) ...[
                        const SizedBox(height: 12),
                        const _ProfileProgress('Memproses akun…'),
                      ],
                      if (_accountError case final message?
                          when !accountState.hasError) ...[
                        const SizedBox(height: 12),
                        HavNoticeBanner(message: message, isError: true),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              const StaggerItem(index: 3, child: SectionHeader('Sinkronisasi')),
              StaggerItem(
                index: 4,
                child: HavCard(
                  child: !isSignedIn
                      ? Text(
                          accountState.isLoading
                              ? 'Menunggu status akun…'
                              : accountState.hasError
                              ? 'Muat ulang status akun untuk melanjutkan.'
                              : account?.googleAvailable == true
                              ? 'Masuk dengan Google untuk mengaktifkan sinkronisasi.'
                              : 'Aplikasi berjalan dalam mode lokal.',
                          style: theme.textTheme.bodySmall,
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Semantics(
                              liveRegion: true,
                              child: syncState.when(
                                skipLoadingOnRefresh: false,
                                loading: () =>
                                    const _ProfileProgress('Menyinkronkan…'),
                                error: (_, _) => const HavNoticeBanner(
                                  message:
                                      'Sinkronisasi gagal. Periksa koneksi '
                                      'dan coba lagi.',
                                  isError: true,
                                ),
                                data: (report) => report == null
                                    ? Text(
                                        'Belum ada sinkronisasi pada sesi ini.',
                                        style: theme.textTheme.bodySmall,
                                      )
                                    : HavNoticeBanner(
                                        message:
                                            'Sinkronisasi selesai. '
                                            '${report.pushed} diunggah, '
                                            '${report.pulled} diunduh.',
                                      ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            FilledButton.icon(
                              style: FilledButton.styleFrom(
                                minimumSize: const Size(48, 48),
                              ),
                              onPressed:
                                  _accountBusy ||
                                      accountState.isLoading ||
                                      accountState.hasError ||
                                      syncState.isLoading
                                  ? null
                                  : () => ref
                                        .read(syncControllerProvider.notifier)
                                        .syncNow(),
                              icon: const Icon(Icons.sync_rounded),
                              label: const Text('Sinkronkan Sekarang'),
                            ),
                          ],
                        ),
                ),
              ),
              const SizedBox(height: 24),
              const SectionHeader('Sinkronisasi Jam'),
              const ProfileGarminCard(),
              const SizedBox(height: 12),
              const ProfileIntervalsCard(),
              const SizedBox(height: 24),
              const StaggerItem(
                index: 5,
                child: SectionHeader('Ambang Zona Pribadi'),
              ),
              StaggerItem(
                index: 6,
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
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Ambang Sprint',
                                style: theme.textTheme.titleSmall,
                              ),
                            ),
                            const SizedBox(width: 8),
                            HavUnitNumber(
                              value: settings.sprintThresholdKmh
                                  .toStringAsFixed(1),
                              unit: 'km/h',
                              fontSize: 17,
                            ),
                          ],
                        ),
                        Slider(
                          value: settings.sprintThresholdKmh.clamp(18, 30),
                          min: 18,
                          max: 30,
                          divisions: 24,
                          onChanged: (v) => ref
                              .read(settingsProvider.notifier)
                              .setSprintThreshold(v),
                        ),
                        const Divider(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Max HR',
                                style: theme.textTheme.titleSmall,
                              ),
                            ),
                            const SizedBox(width: 8),
                            HavUnitNumber(
                              value: '${settings.maxHr.round()}',
                              unit: 'bpm',
                              fontSize: 17,
                            ),
                          ],
                        ),
                        Slider(
                          value: settings.maxHr.clamp(150, 220),
                          min: 150,
                          max: 220,
                          divisions: 70,
                          onChanged: (v) =>
                              ref.read(settingsProvider.notifier).setMaxHr(v),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Berlaku untuk import baru dan recompute split. Ubah split pada match lama untuk menghitung ulang dengan ambang ini.',
                          style: theme.textTheme.labelSmall,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              const SectionHeader('Pembaruan aplikasi'),
              const ProfileUpdateCard(),
              const SizedBox(height: 24),
              const StaggerItem(index: 7, child: SectionHeader('Data Lokal')),
              StaggerItem(
                index: 8,
                child: HavCard(
                  child: Row(
                    children: [
                      const HavIconBadge(
                        icon: Icons.storage_rounded,
                        size: 36,
                        iconSize: 18,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Tersimpan di perangkat',
                              style: theme.textTheme.titleSmall,
                            ),
                            Text(
                              'Data dapat diakses saat offline.',
                              style: theme.textTheme.labelSmall?.copyWith(
                                fontFeatures: const [
                                  ui.FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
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

class _ProfileProgress extends StatelessWidget {
  const _ProfileProgress(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const SizedBox.square(
          dimension: 16,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
        const SizedBox(width: 8),
        Flexible(child: Text(label)),
      ],
    );
  }
}
