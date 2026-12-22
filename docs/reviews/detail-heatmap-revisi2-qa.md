# Audit QA Detail Heatmap Revisi 2

**Verdict `PASS`.** Audit branch `feat/detail-heatmap-core` atas basis `324c618`. Ketiga temuan fitur sebelumnya ditutup.

## Bukti eksekusi

- `flutter test --no-pub --reporter expanded 'test/_qa_detail_heatmap_revisi2_test.dart' --plain-name 'malformed legacy calibration'` → exit 0, 2/2. Pada lebar 360 dp, `cornersJson = '{}'` membuka fallback kalibrasi di Match Detail dan pemberitahuan data lapangan tidak tersedia di Match Recap. Rasio fallback 105/68 diuji dan tombol simpan tetap tersedia.
- `flutter test --no-pub --reporter expanded '--dart-define=QA_HEATMAP_FIT=D:/Users/bpratama/AppData/Roaming/orca/agent-session-attachments/a169e12e-c96e-482b-90d8-1536599b6ddb/25460832266_ACTIVITY.fit' '--dart-define=QA_HEATMAP_DEVICE_SEED=build/pando-rev2-native-fixture'` → exit 0, 64/64 (38 tes bawaan dan 26 tes QA).
- `flutter analyze --no-pub` → exit 1 dengan dua temuan baseline di `lib/features/venues/venue_edit_screen.dart:158` (`curly_braces_in_flow_control_structures`) dan `:234` (`unnecessary_non_null_assertion`).
- `git diff --check 324c618` → exit 0. Pemberitahuan LF/CRLF pada `lib/providers.dart`. `git status --short -- test` kosong setelah harness diarsipkan.
- Pada snapshot Android terisolasi `build/pando-rev2-android-feature`, `flutter pub get --offline` → exit 0 dan registrant Java terbentuk. `flutter build apk --debug --no-pub` → exit 0. Hash delapan sumber fitur terverifikasi sama dengan worktree audit.

## Penutupan temuan dan regresi

- **BLOCKER kalibrasi legacy ditutup.** Provider mengembalikan null untuk JSON objek, JSON cacat, jumlah atau bentuk koordinat salah, angka nonnumerik, koordinat tidak berhingga atau di luar rentang, serta sudut berulang, kolinear, bersilangan, atau cekung. Sebelas kasus negatif lulus. Venue FIT valid memiliki matriks homografi yang sama dengan solver basis dan dimensi 73,8943 × 44,0430 m.
- **MAJOR dimensi parser mentah ditutup.** Match Detail dan ekspor memakai hasil validasi dimensi bersama. Heatmap dengan kalibrasi rusak membuka petunjuk kalibrasi. Ekspor menampilkan keterangan tanpa menggambar kepadatan atau marker lapangan dari data yang tidak tersedia.
- **MAJOR metrik Replay tetap tertutup.** Pada scrub t5, posisi estimasi dan metrik dari rekaman t4 tanpa x/y muncul bersama: 155 bpm, 10,8 km/jam, dan 0,44 km. Kasus jeda 4, 5, 8, 10, dan 11 detik lulus tanpa duplikasi titik akhir.
- FIT 890 titik tetap menghasilkan 102 estimasi tampilan. Heatmap memakai 872 sumber dalam lapangan dan menyaring 18 titik sebelum clamp. Mode Titik posisi memakai 974 marker dalam, termasuk 102 estimasi. Byte FIT dan cache 73.941 byte, KDE asli dalam cache, serta statistik identik. Cache lama dipakai langsung. Kedua mode lulus pada widget 360 dp dan menghasilkan dua PNG berbeda berukuran 1080 × 1920 melalui galeri mock. [Render FIT](detail-heatmap-fit-revisi2-qa.png)
## Verifikasi perangkat

- `adb -s emulator-5588 install build/pando-rev2-android-feature/build/app/outputs/flutter-apk/app-debug.apk` → sukses pada Pixel 8 x86_64 terisolasi. `adb -s emulator-5588 shell am start -W -n com.havlabs.havfc/.MainActivity` → `Status: ok`, `COLD`, `TotalTime: 7986` pada pengulangan. Fixture memakai dua match lokal dari cache FIT hasil harness. DB fixture 20.480 byte dan kedua cache 73.941 byte diverifikasi identik setelah ditransfer.
- Pada 360 dp (`720 × 1600 @ 320 dpi`), match dengan venue rusak membuka tab Heatmap dengan petunjuk kalibrasi dan tile satelit aktif pada peta kalibrasi. Match Recap menampilkan keterangan data lapangan tidak tersedia dan berhasil menyimpan PNG. Match valid menampilkan kedua mode lapangan 2D serta berhasil menyimpan PNG Heatmap dan Titik posisi. [Bukti emulator](detail-heatmap-revisi2-android.png)
- `adb -s emulator-5588 shell content query --uri content://media/external/images/media --projection _id:_display_name:width:height` → tiga PNG berukuran 1080 × 1920. Pembacaan melalui `adb -s emulator-5588 exec-out content read --uri content://media/external/images/media/<id>` mengonfirmasi payload berbeda. Perbedaan piksel antara kedua PNG match valid berada pada panel lapangan di koordinat `(96,1190)–(436,1481)`.

## Utangan baseline

Dua temuan analyzer lama masih ada. Bootstrap Windows tanpa registrant tetap merupakan kondisi lingkungan yang terbukti di basis pada audit Revisi 1. Snapshot Android dengan registrant yang terbentuk lulus startup. Harness QA dan skrip emulator tersimpan di `build/pando-rev2-qa-harness/`. Test sementara dilepas. Kode produksi dan worktree utama tidak diubah.
