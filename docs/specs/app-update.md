# Notifikasi pembaruan aplikasi

## Kontrak untuk UI

Impor `lib/providers.dart`, amati `appUpdateProvider` (`NotifierProvider<AppUpdateNotifier, AppUpdateState>`), dan panggil aksi melalui `.notifier`.

Untuk versi aplikasi terpasang, amati `installedAppVersionProvider` (`FutureProvider<String>`) dari berkas yang sama. `ref.watch(installedAppVersionProvider)` memberikan `AsyncValue<String>` dan dapat dibaca sejak status pembaruan `idle`. Tampilkan versi setelah provider menghasilkan data. Tangani loading dan kegagalan pembacaan secara terpisah dari cek rilis GitHub. `AppUpdateRelease.version` tetap berisi versi rilis GitHub.

| Aksi | Perilaku |
| --- | --- |
| `Future<void> checkForUpdate()` | Cek manual dan tampilkan `error` jika gagal. Jika cek startup masih berjalan, gunakan hasil permintaan yang sama. |
| `Future<void> downloadUpdate()` | Unduh APK pada Android bila tersedia. Pada platform lain atau rilis tanpa APK, buka halaman rilis di browser. |
| `Future<void> installUpdate()` | Buka installer Android dari `readyToInstall`. Jika izin belum ada, buka Settings dan periksa ulang saat pengguna kembali. |

`AppUpdateState` menyediakan `status`, `release`, `progress`, dan `error`. `AppUpdateRelease` berisi `String version`, `Uri releaseUrl`, `Uri? apkUrl`, dan `String? notes`. `progress` bernilai `0.0` sampai `1.0`, atau `null` bila panjang respons tidak diketahui.

| `AppUpdateStatus` | Makna |
| --- | --- |
| `idle` | Belum dicek atau cek startup gagal secara diam-diam. |
| `checking` | Sedang memeriksa versi. |
| `upToDate` | Tidak ada rilis stabil yang lebih baru. |
| `updateAvailable` | Rilis dapat diunduh atau dibuka dari browser. |
| `downloading` | Sedang menulis APK ke cache. |
| `readyToInstall` | APK siap dibuka atau pengguna kembali dari installer. |
| `installing` | Sedang meminta izin atau menyerahkan APK ke installer Android. |
| `error` | Cek manual, download, browser, atau installer gagal. |

`AppUpdateError` berisi `checkFailed`, `downloadFailed`, `apkTooLarge`, `browserUnavailable`, `installPermissionDenied`, dan `installFailed`. Saat aksi gagal, `release` tetap tersedia untuk mengulang aksi. Ulangi cek dengan `checkForUpdate()`, unduh atau buka browser dengan `downloadUpdate()`, dan pemberian izin atau instalasi dengan `installUpdate()` jika APK masih tersedia. `installing` hanya melaporkan peluncuran installer. Android mengelola konfirmasi dan hasil instalasi.

## Rilis, cache, dan Android

- Cek startup berjalan di latar belakang. GET `https://api.github.com/repos/bayumandala/havfc/releases/latest` memerlukan rilis publik yang dapat diakses tanpa token. Abaikan draft dan prerelease. Bandingkan `tag_name` setelah melepas awalan `v` atau `V` dengan versi aplikasi terpasang berdasarkan SemVer. Abaikan metadata build. Ambil asset `.apk` pertama dari `browser_download_url` dan gunakan `html_url` sebagai fallback.
- Android mengunduh via HTTPS, termasuk pada setiap pengalihan. Batas 100 MB (100.000.000 byte) diterapkan pada ukuran respons dan byte yang diterima. Cache `updates/` dibersihkan saat startup dan sebelum unduhan baru. File parsial dihapus saat gagal dan dipindah menjadi APK setelah unduhan lengkap.
- MethodChannel `com.havlabs.havfc/app_update`, metode `installApk({path})`, mengembalikan `launched` atau `permissionDenied`. Android memeriksa bahwa APK berada di cache dan memiliki package name Havfc. `REQUEST_INSTALL_PACKAGES` dan FileProvider `${applicationId}.updates` dengan akses baca sementara hanya mengekspos `cache/updates/`. Pada Android 8 ke atas, pengguna dapat memberi izin melalui `ACTION_MANAGE_UNKNOWN_APP_SOURCES`. Installer dibuka dengan `ACTION_VIEW` dan MIME `application/vnd.android.package-archive`.
- Gunakan kunci penandatanganan rilis yang sama dan naikkan `versionCode` untuk setiap pembaruan APK. Android memverifikasi kompatibilitas tanda tangan saat instalasi.

## Dependensi untuk Flop

Promosikan tiga package yang sudah terkunci sebagai dependensi transitif menjadi dependensi langsung. `package_info_plus` membaca versi terpasang, `url_launcher` membuka halaman rilis di browser, dan `pub_semver` membandingkan versi. Gunakan versi yang sudah ada pada lockfile.
