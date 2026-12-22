import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/widgets.dart';
import '../../providers.dart';

class HomeUpdateBanner extends ConsumerStatefulWidget {
  const HomeUpdateBanner({super.key});

  @override
  ConsumerState<HomeUpdateBanner> createState() => _HomeUpdateBannerState();
}

class _HomeUpdateBannerState extends ConsumerState<HomeUpdateBanner> {
  static const _storageId = 'home.updateBanner.dismissed';

  bool _dismissed = false;

  @override
  Widget build(BuildContext context) {
    final storage = PageStorage.maybeOf(context);
    if (_dismissed ||
        storage?.readState(context, identifier: _storageId) == true) {
      return const SizedBox.shrink();
    }

    final update = ref.watch(appUpdateProvider);
    switch (update.status) {
      case AppUpdateStatus.updateAvailable:
      case AppUpdateStatus.downloading:
      case AppUpdateStatus.readyToInstall:
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: HavCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(child: _ReleaseTitle(update.release)),
                    IconButton(
                      tooltip: 'Tutup pemberitahuan pembaruan',
                      constraints: const BoxConstraints(
                        minWidth: 48,
                        minHeight: 48,
                      ),
                      onPressed: () {
                        storage?.writeState(
                          context,
                          true,
                          identifier: _storageId,
                        );
                        setState(() => _dismissed = true);
                      },
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                _UpdateControls(update),
              ],
            ),
          ),
        );
      default:
        return const SizedBox.shrink();
    }
  }
}

class ProfileUpdateCard extends ConsumerWidget {
  const ProfileUpdateCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final update = ref.watch(appUpdateProvider);
    final installedVersion = ref.watch(installedAppVersionProvider);
    return HavCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          installedVersion.when(
            skipLoadingOnRefresh: false,
            data: (version) => Text('Versi terpasang: $version'),
            loading: () => const Text('Memuat versi terpasang…'),
            error: (_, _) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Versi terpasang gagal dibaca.'),
                TextButton(
                  style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                  onPressed: () => ref.invalidate(installedAppVersionProvider),
                  child: const Text('Muat ulang versi'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (update.release != null &&
              (update.status == AppUpdateStatus.updateAvailable ||
                  update.status == AppUpdateStatus.downloading ||
                  update.status == AppUpdateStatus.readyToInstall ||
                  update.status == AppUpdateStatus.installing)) ...[
            _ReleaseTitle(update.release),
            const SizedBox(height: 8),
          ],
          _UpdateControls(update),
        ],
      ),
    );
  }
}

class _ReleaseTitle extends StatelessWidget {
  const _ReleaseTitle(this.release);

  final AppUpdateRelease? release;

  @override
  Widget build(BuildContext context) {
    final version = release?.version;
    return Text(
      version == null ? 'Pembaruan tersedia' : 'Versi $version tersedia',
      style: Theme.of(context).textTheme.titleSmall,
    );
  }
}

class _UpdateControls extends ConsumerWidget {
  const _UpdateControls(this.update);

  final AppUpdateState update;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(appUpdateProvider.notifier);
    return switch (update.status) {
      AppUpdateStatus.idle => _UpdateButton(
        'Cek Pembaruan',
        onPressed: notifier.checkForUpdate,
      ),
      AppUpdateStatus.checking => const Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _UpdateProgress('Memeriksa pembaruan…'),
          _UpdateButton('Cek Pembaruan'),
        ],
      ),
      AppUpdateStatus.upToDate => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Sudah versi terbaru'),
          _UpdateButton('Cek Pembaruan', onPressed: notifier.checkForUpdate),
        ],
      ),
      AppUpdateStatus.updateAvailable => _UpdateButton(
        update.release?.apkUrl == null
            ? 'Buka halaman rilis'
            : 'Unduh pembaruan',
        onPressed: notifier.downloadUpdate,
      ),
      AppUpdateStatus.downloading => _UpdateProgress(
        'Mengunduh pembaruan…',
        value: update.progress,
      ),
      AppUpdateStatus.readyToInstall => _UpdateButton(
        'Instal pembaruan',
        onPressed: notifier.installUpdate,
      ),
      AppUpdateStatus.installing => const _UpdateProgress(
        'Membuka pemasang Android…',
      ),
      AppUpdateStatus.error => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          HavNoticeBanner(message: _errorMessage(update.error), isError: true),
          const SizedBox(height: 8),
          _UpdateButton('Coba lagi', onPressed: _retryAction(notifier)),
        ],
      ),
    };
  }

  VoidCallback _retryAction(AppUpdateNotifier notifier) {
    if (update.release == null) return notifier.checkForUpdate;

    return switch (update.error) {
      AppUpdateError.downloadFailed ||
      AppUpdateError.apkTooLarge ||
      AppUpdateError.browserUnavailable => notifier.downloadUpdate,
      AppUpdateError.installPermissionDenied ||
      AppUpdateError.installFailed => notifier.installUpdate,
      AppUpdateError.checkFailed || null => notifier.checkForUpdate,
    };
  }

  String _errorMessage(AppUpdateError? error) => switch (error) {
    AppUpdateError.downloadFailed =>
      'Pembaruan gagal diunduh. Periksa koneksi internet.',
    AppUpdateError.apkTooLarge => 'Ukuran APK melebihi batas unduhan aplikasi.',
    AppUpdateError.browserUnavailable =>
      'Halaman rilis gagal dibuka di browser.',
    AppUpdateError.installPermissionDenied =>
      'Izinkan Havfc memasang pembaruan di Setelan Android.',
    AppUpdateError.installFailed => 'Pemasang pembaruan gagal dibuka.',
    AppUpdateError.checkFailed ||
    null => 'Pembaruan gagal diperiksa. Periksa koneksi internet.',
  };
}

class _UpdateButton extends StatelessWidget {
  const _UpdateButton(this.label, {this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      style: OutlinedButton.styleFrom(minimumSize: const Size(48, 48)),
      onPressed: onPressed,
      child: Text(label, textAlign: TextAlign.center),
    );
  }
}

class _UpdateProgress extends StatelessWidget {
  const _UpdateProgress(this.label, {this.value});

  final String label;
  final double? value;

  @override
  Widget build(BuildContext context) {
    final progress = value;
    final percent = progress == null ? null : '${(progress * 100).round()}%';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(percent == null ? label : '$label $percent'),
        const SizedBox(height: 8),
        LinearProgressIndicator(value: progress, semanticsLabel: label),
        const SizedBox(height: 8),
      ],
    );
  }
}
