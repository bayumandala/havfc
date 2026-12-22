# Detail Heatmap — Kontrak Jejak GPS dan Replay

## Kontrak core

- `interpolateTrackForDisplay(List<TrackPoint> points)` menghasilkan daftar `DisplayTrackPoint` kronologis yang hanya dipakai untuk tampilan. Setiap titik memuat `t` (detik sesi), `lat`, `lon`, pasangan proyeksi opsional `x/y`, dan `isEstimated` (false untuk titik dari cache, true untuk sisipan).
- Untuk tiap pasang titik sumber berurutan, sisipkan titik pada offset 5, 10, 15, dan seterusnya, selama offset lebih kecil dari jeda. Interpolasi linear menggunakan fraksi offset/jeda untuk lat/lon dan x/y jika kedua ujung punya pasangan proyeksi.
- Setelah titik sumber pada 0 detik, jeda 4 menghasilkan titik asli di 4, jeda 5 menghasilkan titik asli di 5, jeda 8 menghasilkan estimasi di 5 dan titik asli di 8, jeda 11 menghasilkan estimasi di 5 dan 10 serta titik asli di 11. Jeda 10 hanya menghasilkan estimasi di 5 dan titik asli di 10. Titik bertimestamp sama dipertahankan tanpa sisipan. Jika input tidak berurutan, urutkan salinan dan pertahankan urutan input pada timestamp yang sama.
- Daftar kosong menghasilkan daftar kosong. Satu titik menghasilkan satu titik asli. Timestamp sesi harus berhingga, sesuai cache yang valid.

## Pemakaian oleh Sula

- Gunakan `ref.watch(gpsPlotPointsProvider(cache))` untuk Jejak GPS. Gambar daftar dalam urutan waktu dan gunakan `isEstimated` untuk menandai estimasi pada marker/legenda. Jika marker merepresentasikan seluruh rangkaian titik, pertahankan interval maksimal 5 detik dengan memakai daftar lengkap.
- Gunakan `ref.watch(replayPointsProvider(cache))` untuk Replay 2D. Provider memilih titik sumber berpasangan x/y sebelum interpolasi agar urutan yang dapat digambar juga berinterval maksimal 5 detik. Gunakan timestamp untuk scrubber dan x/y untuk kanvas. Properti `isEstimated` tersedia untuk pemain/jejak.
- Kedua provider menurunkan data dari `TrackCache` yang telah dibaca lewat `loadCache`. State loading/error mengikuti hasil pembacaan cache. Tampilkan empty state jika cache tidak tersedia, plot kosong, atau replay tidak punya proyeksi. Kegagalan membaca cache tetap ditangani oleh pemanggil `loadCache`.
## Heatmap dan Titik posisi pada layar dan ekspor PNG

- Gunakan `ref.watch(pitchDisplayProvider((cache: cache, venue: venue)))` di layar dan sumber ekspor yang sama. Hasil `PitchDisplayData?` memuat `points` (seluruh klasifikasi), `insidePoints` (marker), `kde`, `kdeCols`, dan `kdeRows`. Tanpa venue, atau jika homografi tidak dapat dibentuk, tampilkan state kalibrasi. Hasil valid tanpa titik dalam lapangan memiliki marker kosong dan grid nol.
- Core memproyeksikan ulang lat/lon titik sumber pada cache dan lat/lon estimasi dari Jejak GPS menggunakan empat sudut venue. `PitchDisplayPoint.location` bernilai `PitchLocation.inside` untuk koordinat proyeksi dalam [0,1] pada kedua sumbu, termasuk garis dengan toleransi pembulatan 1e-8. `outside` berarti melewati batas, dan `unavailable` berarti proyeksi tidak terdefinisi atau tidak berhingga. Klasifikasi memakai hasil mentah sebelum clamp. Sesudah klasifikasi, koordinat dalam diclamp untuk menghilangkan selisih pembulatan di garis.
- Heatmap memakai grid KDE dari titik sumber yang berstatus `inside`, dengan parameter dan ukuran grid bawaan sama seperti cache. Titik posisi memakai `insidePoints`, yang mencakup estimasi Jejak GPS jika proyeksi lat/lon estimasinya sendiri berstatus `inside`. Estimasi luar atau tidak terproyeksi tersaring. `PitchDisplayPoint.isEstimated` dapat dipakai untuk membedakan marker. Estimasi tidak berkontribusi pada KDE atau statistik.
- FIT 25460832266 menurut diagnosis QA memiliki 890 titik sumber, 872 di dalam (762 kiri, 110 kanan) dan 18 di luar. Heatmap baru memakai 872 titik sebagai sumber KDE. Marker dapat berjumlah lebih banyak karena estimasi dalam-lapangan.
- FIT mentah, titik sumber, KDE lama di cache dan statistik tersimpan dipertahankan. Sesi dengan cache lama memakai derivasi ini tanpa migrasi atau impor ulang. Titik sumber adalah titik hasil pipeline lama yang dibaca dari cache. Pembacaan cache tetap melalui `loadCache`.

## Metrik Replay

- Ambil `ref.watch(replayTelemetryProvider(cache))` dan panggil `ReplayTelemetry.at(t)` untuk memilih `TrackPoint?` sumber terakhir dengan waktu sesi <= `t`. Timestamp kembar memilih titik terakhir dalam urutan cache. Hasil null sebelum titik pertama atau jika cache kosong.
- Gunakan `hr`, `speedKmh`, dan `distanceM` dari hasil tersebut. Telemetri mencakup semua titik cache, termasuk titik tanpa x/y dan titik di luar lapangan. Untuk scrub t=5 pada contoh QA, posisi memakai `replayPointsProvider` dan metrik berasal dari titik t=4 dengan 155 bpm, 10,8 km/jam, dan 440 m.

## Validasi kalibrasi dan dimensi

- Gunakan `PitchCalibrator.dimensionsForVenue(Venue? venue)` dari `lib/domain/services/pitch_calibrator.dart` sebagai sumber dimensi bersama untuk detail pertandingan, Heatmap, daftar venue, dan ekspor PNG. Hasilnya `({double lengthM, double widthM})?` dalam meter. Kalibrasi valid menggunakan rata-rata sisi berlawanan dari empat sudut TL/TR/BR/BL. Venue kosong, data rusak atau kalibrasi degenerat memberi null. UI dapat memakai rasio kanvas 105/68 saat hasil null dan menampilkan state kalibrasi di tampilan yang membutuhkan venue. Getter lama `VenueCorners.dimensionsM` memakai validasi yang sama dan memberi panjang/lebar 0 pada data invalid.
- `VenueCorners.fromVenue` dan `VenueCorners.parse` mengembalikan daftar sudut kosong untuk JSON tidak valid, bentuk seperti `{}`, jumlah selain empat, atau pasangan koordinat yang tidak numerik, tidak berhingga, atau di luar rentang geografis. Empat sudut berisi angka yang valid dapat dibaca untuk diedit. Sudut berulang, segaris, cekung, bersilangan, atau homografi yang gagal dihitung memberi `VenueCorners.homography == null`. Kasus tersebut juga memberi `pitchDisplayProvider == null`, sehingga layar dan ekspor menampilkan fallback kalibrasi.
- Untuk empat sudut yang valid, proyeksi tetap memakai solver homografi yang sama. Toleransi inklusif 1e-8 untuk batas lapangan hanya berlaku saat klasifikasi titik setelah proyeksi.
