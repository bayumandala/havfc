import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/remote/app_update_service.dart';
import '../domain/models/app_update.dart';

final installedAppVersionProvider = FutureProvider<String>(
  (ref) => AppUpdateService().installedVersion(),
);

final appUpdateProvider = NotifierProvider<AppUpdateNotifier, AppUpdateState>(
  AppUpdateNotifier.new,
);

class AppUpdateNotifier extends Notifier<AppUpdateState> {
  final _service = AppUpdateService();
  Future<void>? _pendingCheck;
  bool _reportCheckError = false;
  bool _openingBrowser = false;
  String? _apkPath;

  @override
  AppUpdateState build() {
    unawaited(
      Future<void>.microtask(() async {
        if (ref.mounted) await _check(manual: false, startup: true);
      }),
    );
    return const AppUpdateState(AppUpdateStatus.idle);
  }

  Future<void> checkForUpdate() => _check(manual: true);

  bool get _busy =>
      _openingBrowser ||
      state.status == AppUpdateStatus.checking ||
      state.status == AppUpdateStatus.downloading ||
      state.status == AppUpdateStatus.installing;

  Future<void> _check({required bool manual, bool startup = false}) async {
    final pending = _pendingCheck;
    if (pending != null) {
      _reportCheckError |= manual;
      return pending;
    }
    if (_busy) return;
    _reportCheckError = manual;
    final previousRelease = state.release;
    final operation = Future<void>.microtask(() async {
      try {
        if (startup && _service.canInstallApk) await _service.cleanCache();
        final release = await _service.check();
        if (!ref.mounted) return;
        if (release?.version != previousRelease?.version ||
            release?.apkUrl != previousRelease?.apkUrl) {
          _apkPath = null;
        }
        if (release == null) {
          state = const AppUpdateState(AppUpdateStatus.upToDate);
        } else {
          _showRelease(release);
        }
      } catch (_) {
        if (!ref.mounted) return;
        state = _reportCheckError
            ? AppUpdateState(
                AppUpdateStatus.error,
                release: previousRelease,
                error: AppUpdateError.checkFailed,
              )
            : const AppUpdateState(AppUpdateStatus.idle);
      } finally {
        _pendingCheck = null;
      }
    });
    _pendingCheck = operation;
    state = AppUpdateState(AppUpdateStatus.checking, release: previousRelease);
    await operation;
  }

  Future<void> downloadUpdate() async {
    final release = state.release;
    if (_busy || release == null) return;
    final url = release.apkUrl;
    if (!_service.canInstallApk || url == null) {
      _openingBrowser = true;
      try {
        await _service.openRelease(release.releaseUrl);
        if (ref.mounted) _showRelease(release);
      } catch (_) {
        _showError(release, AppUpdateError.browserUnavailable);
      } finally {
        _openingBrowser = false;
      }
      return;
    }

    _apkPath = null;
    state = AppUpdateState(AppUpdateStatus.downloading, release: release);
    final progress = ValueNotifier<double?>(null);
    progress.addListener(() {
      if (ref.mounted) {
        state = AppUpdateState(
          AppUpdateStatus.downloading,
          release: release,
          progress: progress.value,
        );
      }
    });
    try {
      _apkPath = await _service.download(url, progress);
      if (ref.mounted) _showRelease(release);
    } catch (error) {
      _showError(
        release,
        error is AppUpdateError ? error : AppUpdateError.downloadFailed,
      );
    } finally {
      progress.dispose();
    }
  }

  Future<void> installUpdate() async {
    final release = state.release;
    final path = _apkPath;
    if (_busy || release == null || path == null) return;
    state = AppUpdateState(AppUpdateStatus.installing, release: release);
    try {
      await _service.installApk(path);
      if (ref.mounted) _showRelease(release);
    } catch (error) {
      _showError(
        release,
        error is AppUpdateError ? error : AppUpdateError.installFailed,
      );
    }
  }

  void _showRelease(AppUpdateRelease release) {
    state = AppUpdateState(
      _apkPath == null
          ? AppUpdateStatus.updateAvailable
          : AppUpdateStatus.readyToInstall,
      release: release,
    );
  }

  void _showError(AppUpdateRelease release, AppUpdateError error) {
    if (ref.mounted) {
      state = AppUpdateState(
        AppUpdateStatus.error,
        release: release,
        error: error,
      );
    }
  }
}
