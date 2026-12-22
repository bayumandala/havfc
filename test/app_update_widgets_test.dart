import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:havfc/core/theme/app_theme.dart';
import 'package:havfc/features/app_update/app_update_widgets.dart';
import 'package:havfc/providers.dart';
import 'package:material_ui/material_ui.dart';

final _release = AppUpdateRelease(
  version: '2.0.0',
  releaseUrl: Uri.parse('https://example.com/releases/2.0.0'),
  apkUrl: Uri.parse('https://example.com/havfc.apk'),
);

class _FakeUpdateNotifier extends AppUpdateNotifier {
  int checks = 0;
  int downloads = 0;
  int installs = 0;

  @override
  AppUpdateState build() => const AppUpdateState(AppUpdateStatus.idle);

  void show(AppUpdateState next) => state = next;

  @override
  Future<void> checkForUpdate() async {
    checks++;
    show(const AppUpdateState(AppUpdateStatus.checking));
  }

  @override
  Future<void> downloadUpdate() async {
    downloads++;
    show(AppUpdateState(AppUpdateStatus.downloading, release: _release));
  }

  @override
  Future<void> installUpdate() async {
    installs++;
    show(AppUpdateState(AppUpdateStatus.installing, release: _release));
  }
}

Future<void> _pumpUpdate(
  WidgetTester tester,
  _FakeUpdateNotifier notifier,
  Widget child,
) async {
  tester.view.physicalSize = const Size(360, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appUpdateProvider.overrideWith(() => notifier),
        installedAppVersionProvider.overrideWith((ref) async => '1.0.0'),
      ],
      child: MaterialApp(
        theme: AppTheme.light(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(2)),
          child: child!,
        ),
        home: Scaffold(body: ListView(children: [child])),
      ),
    ),
  );
  await tester.pump();
}

void main() {
  testWidgets(
    'Home only shows actionable states and keeps dismissal on remount',
    (tester) async {
      final update = _FakeUpdateNotifier();
      final homeVisible = ValueNotifier(true);
      addTearDown(homeVisible.dispose);
      await _pumpUpdate(
        tester,
        update,
        ValueListenableBuilder(
          valueListenable: homeVisible,
          builder: (_, visible, _) =>
              visible ? const HomeUpdateBanner() : const SizedBox.shrink(),
        ),
      );

      for (final status in [
        AppUpdateStatus.idle,
        AppUpdateStatus.checking,
        AppUpdateStatus.upToDate,
        AppUpdateStatus.installing,
        AppUpdateStatus.error,
      ]) {
        update.show(AppUpdateState(status, release: _release));
        await tester.pump();
        expect(find.text('Versi 2.0.0 tersedia'), findsNothing);
      }

      update.show(
        AppUpdateState(AppUpdateStatus.updateAvailable, release: _release),
      );
      await tester.pump();
      expect(find.text('Versi 2.0.0 tersedia'), findsOneWidget);
      await tester.tap(find.text('Unduh pembaruan'));
      await tester.pump();
      expect(update.downloads, 1);
      expect(
        tester
            .widget<LinearProgressIndicator>(
              find.byType(LinearProgressIndicator),
            )
            .value,
        isNull,
      );

      update.show(
        AppUpdateState(
          AppUpdateStatus.downloading,
          release: _release,
          progress: 0.42,
        ),
      );
      await tester.pump();
      expect(
        tester
            .widget<LinearProgressIndicator>(
              find.byType(LinearProgressIndicator),
            )
            .value,
        0.42,
      );

      update.show(
        AppUpdateState(AppUpdateStatus.readyToInstall, release: _release),
      );
      await tester.pump();
      await tester.tap(find.text('Instal pembaruan'));
      await tester.pump();
      expect(update.installs, 1);
      expect(find.text('Versi 2.0.0 tersedia'), findsNothing);

      update.show(
        AppUpdateState(AppUpdateStatus.readyToInstall, release: _release),
      );
      await tester.pump();
      final dismiss = find.byTooltip('Tutup pemberitahuan pembaruan');
      expect(tester.getSize(dismiss).shortestSide, greaterThanOrEqualTo(48));
      await tester.tap(dismiss);
      await tester.pump();
      expect(find.text('Versi 2.0.0 tersedia'), findsNothing);
      homeVisible.value = false;
      await tester.pump();
      homeVisible.value = true;
      await tester.pump();
      expect(find.text('Versi 2.0.0 tersedia'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Profil shows installed version and check feedback', (
    tester,
  ) async {
    final update = _FakeUpdateNotifier();
    await _pumpUpdate(tester, update, const ProfileUpdateCard());
    expect(find.text('Versi terpasang: 1.0.0'), findsOneWidget);

    final check = find.widgetWithText(OutlinedButton, 'Cek Pembaruan');
    expect(tester.getSize(check).height, greaterThanOrEqualTo(48));
    await tester.tap(check);
    await tester.pump();
    expect(tester.widget<OutlinedButton>(check).onPressed, isNull);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);

    update.show(const AppUpdateState(AppUpdateStatus.upToDate));
    await tester.pump();
    expect(find.text('Sudah versi terbaru'), findsOneWidget);
    expect(tester.widget<OutlinedButton>(check).onPressed, isNotNull);
    expect(update.checks, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Profil retries the action for each error and release state', (
    tester,
  ) async {
    final update = _FakeUpdateNotifier();
    await _pumpUpdate(tester, update, const ProfileUpdateCard());
    final cases = {
      AppUpdateError.checkFailed: (
        'Pembaruan gagal diperiksa. Periksa koneksi internet.',
        (1, 0, 0),
      ),
      AppUpdateError.downloadFailed: (
        'Pembaruan gagal diunduh. Periksa koneksi internet.',
        (0, 1, 0),
      ),
      AppUpdateError.apkTooLarge: (
        'Ukuran APK melebihi batas unduhan aplikasi.',
        (0, 1, 0),
      ),
      AppUpdateError.browserUnavailable: (
        'Halaman rilis gagal dibuka di browser.',
        (0, 1, 0),
      ),
      AppUpdateError.installPermissionDenied: (
        'Izinkan Havfc memasang pembaruan di Setelan Android.',
        (0, 0, 1),
      ),
      AppUpdateError.installFailed: (
        'Pemasang pembaruan gagal dibuka.',
        (0, 0, 1),
      ),
      null: ('Pembaruan gagal diperiksa. Periksa koneksi internet.', (1, 0, 0)),
    };
    for (final entry in cases.entries) {
      final (message, expectedWithRelease) = entry.value;
      for (final release in [_release, null]) {
        update.show(
          AppUpdateState(
            AppUpdateStatus.error,
            error: entry.key,
            release: release,
          ),
        );
        await tester.pump();
        expect(find.text(message), findsOneWidget);
        final checks = update.checks;
        final downloads = update.downloads;
        final installs = update.installs;
        await tester.tap(find.text('Coba lagi'));
        await tester.pump();
        expect(
          (
            update.checks - checks,
            update.downloads - downloads,
            update.installs - installs,
          ),
          release == null ? (1, 0, 0) : expectedWithRelease,
          reason: 'Error ${entry.key}, release ${release?.version}',
        );
      }
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Profil shows version and switches download to progress and install',
    (tester) async {
      final update = _FakeUpdateNotifier();
      await _pumpUpdate(tester, update, const ProfileUpdateCard());
      update.show(
        AppUpdateState(AppUpdateStatus.updateAvailable, release: _release),
      );
      await tester.pump();
      expect(find.text('Versi 2.0.0 tersedia'), findsOneWidget);
      await tester.tap(find.text('Unduh pembaruan'));
      await tester.pump();
      expect(update.downloads, 1);
      expect(
        tester
            .widget<LinearProgressIndicator>(
              find.byType(LinearProgressIndicator),
            )
            .value,
        isNull,
      );

      update.show(
        AppUpdateState(
          AppUpdateStatus.downloading,
          release: _release,
          progress: 0.5,
        ),
      );
      await tester.pump();
      expect(find.text('Mengunduh pembaruan… 50%'), findsOneWidget);

      update.show(
        AppUpdateState(AppUpdateStatus.readyToInstall, release: _release),
      );
      await tester.pump();
      await tester.tap(find.text('Instal pembaruan'));
      await tester.pump();
      expect(find.text('Membuka pemasang Android…'), findsOneWidget);
      expect(update.installs, 1);
      expect(tester.takeException(), isNull);
    },
  );
}
