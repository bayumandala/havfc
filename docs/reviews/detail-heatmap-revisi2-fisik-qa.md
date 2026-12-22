# Debug fisik Detail Heatmap Revisi 2

**Verdict `PASS` untuk startup dan alur FIT lokal pada perangkat fisik.** Flop menyelesaikan pemasangan setelah konfirmasi di perangkat. Pando memverifikasi APK terpasang, Home, kedua mode, serta dua PNG di galeri Android.

## Verifikasi pada perangkat fisik

- `adb devices -l` → serial `a4485312d758`, model `25099RP13G`, status `device`. `adb -s a4485312d758 shell wm size` → `1600x2560`. `adb -s a4485312d758 shell wm density` → `320`.
- `adb -s a4485312d758 shell pm path com.havlabs.havfc` mengembalikan APK terpasang. SHA-256 APK terpasang sama dengan [snapshot debug](../../build/pando-rev2-android-physical/build/app/outputs/flutter-apk/app-debug.apk), `a20fe5c29ebfca5eb748b8b36a9601143107e1f4721e8e686268794aa9cf80b7`. Build dan instalasi ulang tidak diperlukan untuk pengujian ini.
- `adb -s a4485312d758 shell am start -W -n com.havlabs.havfc/.MainActivity` → exit 0, `Status: ok`, `LaunchState: COLD`, `TotalTime: 3981`, `WaitTime: 4009`. Home diverifikasi melalui `uiautomator dump` dan tangkapan `adb -s a4485312d758 exec-out screencap -p`. `adb -s a4485312d758 logcat -d --pid=<PID aplikasi>` → 0 baris error `GeneratedPluginRegistrant` atau `No JNI instance is available`.
- APK ini berjalan dalam mode lokal. Daftar awal berisi 0 match dan 0 venue. FIT `25460832266_ACTIVITY.fit` sebesar 58.959 byte disalin ke Downloads melalui `adb -s a4485312d758 push <FIT> /sdcard/Download/25460832266_ACTIVITY.fit`, lalu dipilih dan disimpan sekali melalui impor aplikasi. Venue uji `QADuganHeatmap` dikalibrasi lewat empat sudut yang diberikan. Aplikasi memasangkan venue itu otomatis. Match tampil dengan jarak 3,44 km dan top speed 18,2 km/jam.
- Mode Heatmap menampilkan KDE dalam kanvas lapangan. Mode Titik posisi menampilkan titik GPS dan penanda estimasi beserta legenda. [Bukti layar fisik](detail-heatmap-revisi2-fisik-android.png)
- `adb -s a4485312d758 shell content query --uri content://media/external/images/media --projection _id:_display_name:width:height` mengonfirmasi dua ekspor baru. Pembacaan `adb -s a4485312d758 exec-out content read --uri content://media/external/images/media/<id>` memastikan kedua file berupa PNG 1080 × 1920. Heatmap ID `181236`, 188.665 byte. Titik posisi ID `181237`, 192.063 byte. Piksel ekspor berbeda hanya di area panel lapangan `(96,1190)–(436,1481)`. [PNG Heatmap](../../build/pando-rev2-android-physical/designated-device/physical-export-heatmap.png) · [PNG Titik posisi](../../build/pando-rev2-android-physical/designated-device/physical-export-titik-posisi.png)

Fallback kalibrasi legacy rusak tetap tercakup oleh widget dan emulator pada [audit Revisi 2](detail-heatmap-revisi2-qa.md). Salinan FIT, venue uji, match lokal, dan dua PNG tersimpan di perangkat. Sesi yang tersimpan di Supabase berada di luar APK QA lokal ini. Worktree Heatmap masih berisi perubahan fitur dan belum siap untuk cherry-pick login. Kode produksi dan worktree utama tidak diubah.

## Riwayat hambatan pemasangan

**Gate pemasangan `BLOCKED`.** Build berhasil. Android membatalkan instalasi dua kali. Startup, Home, dan uji fitur di perangkat fisik masih menunggu persetujuan pemasangan di perangkat.

## Bukti eksekusi

- `adb devices -l` → `a4485312d758 device product:flute_global model:25099RP13G device:flute`. Identitas cocok sebelum build dan pada kedua upaya. `adb -s a4485312d758 shell pm list packages com.havlabs.havfc` mengembalikan daftar kosong setelah kedua upaya.
- Snapshot `build/pando-rev2-android-physical` berisi salinan sumber yang diperlukan. `flutter pub get --offline` → exit 0, `android/app/src/main/java/io/flutter/plugins/GeneratedPluginRegistrant.java` tersedia. `flutter build apk --debug --no-pub` → exit 0 dalam 77,7 detik. [APK debug snapshot](../../build/pando-rev2-android-physical/build/app/outputs/flutter-apk/app-debug.apk)
- `adb -s a4485312d758 install build/pando-rev2-android-physical/build/app/outputs/flutter-apk/app-debug.apk` → exit 1 pada kedua upaya dengan `INSTALL_FAILED_USER_RESTRICTED: Install canceled by user`. Logcat `PKMSImpl` mengonfirmasi `assertCallerAndPackage ... packageName: com.havlabs.havfc, msg=Install canceled by user`. Log terdahulu menunjukkan aktivitas persetujuan Xiaomi `com.miui.permcenter.install.AdbInstallActivity`.

## Status fitur fisik

Home, sesi FIT, Heatmap, Titik posisi, galeri PNG, dan tangkapan layar aplikasi belum dapat diperiksa sampai perangkat mengizinkan pemasangan APK. File FIT belum dikirim atau diimpor. Bukti fallback kalibrasi dan ekspor dari emulator tetap tersedia pada [audit Revisi 2](detail-heatmap-revisi2-qa.md).

Pemilik perangkat perlu menyetujui pemasangan Havfc pada perangkat saat perintah diulang. Jika persetujuan USB dikelola oleh pengaturan perangkat, pemilik perlu meninjau izin tersebut. Kode produksi, worktree utama, dan pengaturan perangkat tidak diubah.

## Pengulangan setelah persetujuan pemilik

- `adb devices -l` kembali menunjukkan `a4485312d758`, model `25099RP13G`, status `device`. APK yang sama (187.713.183 byte) dipakai langsung.
- `adb -s a4485312d758 install build/pando-rev2-android-physical/build/app/outputs/flutter-apk/app-debug.apk` → exit 1, `INSTALL_FAILED_USER_RESTRICTED: Install canceled by user`. `adb -s a4485312d758 logcat -d -s PKMSImpl:E` mengonfirmasi peristiwa baru pukul 14:27:46, `assertCallerAndPackage ... packageName: com.havlabs.havfc, msg=Install canceled by user`.
- `adb -s a4485312d758 shell pm path com.havlabs.havfc` kosong. Tidak ada startup, pengujian Home, impor FIT, ekspor PNG, atau tangkapan layar aplikasi pada pengulangan ini. Perangkat masih menolak pada tahap persetujuan pemasangan. Log hanya menunjukkan pembatalan dari sistem, tanpa membuktikan tindakan pemilik.

