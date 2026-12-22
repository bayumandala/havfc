# Audit QA Detail Heatmap

**Verdict `FAIL`**. Audit branch `feat/detail-heatmap-core` terhadap basis `324c618`. Worktree utama dan kode produksi tidak diubah.

## Bukti eksekusi

- `flutter test --no-pub` → exit 0, 38/38 tes bawaan.
- `flutter test --no-pub --reporter expanded '--dart-define=QA_HEATMAP_FIT=D:/Users/bpratama/AppData/Roaming/orca/agent-session-attachments/a169e12e-c96e-482b-90d8-1536599b6ddb/25460832266_ACTIVITY.fit' 'test/_qa_detail_heatmap_test.dart'` → exit 1, 8 lulus dan 1 gagal. Harness sementara mencakup kasus 4/5/8/10/11 detik, posisi linear, label estimasi, dan titik akhir tanpa duplikasi.
- `flutter analyze --no-pub` → exit 1 dengan dua temuan baseline di `lib/features/venues/venue_edit_screen.dart`. Baris 158 `curly_braces_in_flow_control_structures` dan baris 234 `unnecessary_non_null_assertion`.
- `git diff --check 324c618` → exit 0 dengan pemberitahuan konversi LF/CRLF. Diff parser, store cache, analytics engine, repository, dan bootstrap Android terhadap basis kosong.
- `flutter build apk --debug --no-pub` → exit 0, APK debug dibangun. `adb -s emulator-5588 install build/app/outputs/flutter-apk/app-debug.apk` → sukses. `adb -s emulator-5588 shell am start -W -n com.havlabs.havfc/.MainActivity` dan `adb -s emulator-5588 logcat -d -t 2500` mereproduksi kegagalan saat startup.

## FIT dan tampilan

- Pada FIT `25460832266_ACTIVITY.fit`, terdapat 890 titik sumber. Sebanyak 872 masuk lapangan (762 kiri, 110 kanan) dan 18 tetap diproyeksikan ke tepi oleh implementasi yang diaudit. Provider Jejak GPS dan Replay masing-masing menghasilkan 992 posisi, termasuk 102 estimasi. Interval posisi tampilan maksimum 5 detik.
- Isi file FIT, cache gzip lama 73.941 byte, dan grid KDE 60 × 40 identik setelah provider dibaca. Cache format lama dipakai langsung tanpa impor ulang.
- Kedua painter dirender dari grid yang sama pada 360 × 215 piksel. Di hotspot sekunder kanan pada x327/y73, warna berubah dari `RGB(156,181,134)` menjadi `RGB(232,168,97)`. Jarak RGB terhadap warna lapangan yang sama naik dari 14,2 menjadi 98,9. Ini ukuran perubahan warna pada sampel, bukan rasio aksesibilitas. Gradien lebih halus dan uji densitas 1 menghasilkan token `heatPeak` tepat. [Perbandingan render](detail-heatmap-fit-qa.png)
- Widget 360 × 800 dp lulus untuk penanda titik GPS asli/estimasi, pemulihan error cache dengan Coba lagi, dan scrub ke 5 detik ketika kedua titik sumber punya proyeksi. Pengujian batas terpisah gagal ketika titik sumber terakhir tidak memiliki x/y.

## Temuan

- `[MAJOR]` **Owner: Sula**, `lib/features/match_detail/match_detail_screen.dart:1374` dan `:1433`. Pemilihan telemetri untuk Replay menyaring titik sumber lewat pasangan x/y. Reproduksi dengan cache valid berisi titik t=0 (x/y lengkap, 145 bpm, 2 m/s, 100 m), titik t=4 (x/y kosong, 155 bpm, 3 m/s, 440 m), dan titik t=8 (x/y lengkap). Buka 2D Replay pada lebar 360 dp lalu scrub ke t=5. Posisi estimasi muncul, tetapi metrik aktual `145 bpm / 7.2 km/h / 0.10 km`, seharusnya `155 bpm / 10.8 km/h / 0.44 km`. Posisi dan telemetri perlu memilih sumber sesuai kontraknya masing-masing. Reproduksi otomatis adalah tes `360dp estimated position uses latest original telemetry without projection` dari perintah harness di atas.
- `[BLOCKER]` **Owner: Bing**, `lib/main.dart:12` (startup Android). Pada emulator Pixel 8 x86_64 `720 × 1600 @ 320 dpi`, instalasi berhasil tetapi aplikasi tertahan di splash pada dua startup. Logcat `ClassNotFoundException: io.flutter.plugins.GeneratedPluginRegistrant`, disusul `Unhandled Exception: No JNI instance is available` di `SharedPreferences.getInstance`. Bootstrap Android dan dependensi identik dengan basis. Status penyebab terhadap baseline belum diverifikasi pada APK basis. Bukti tile satelit aktif tidak tersedia sampai APK bisa melewati startup di perangkat atau emulator.

File tes sementara dilepas setelah audit. Detail Heatmap belum lolos QA.
