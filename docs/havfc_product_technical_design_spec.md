# Havfc — Product & Technical Design Specification (v1.0)

> **Ekosisem**: HAV LABS (selaras dengan Haven, Havvr, Havex)  
> **Kategori**: Personal Football Performance Analytics (Mobile App — Android & iOS)  
> **Sumber Data Utama**: Garmin Forerunner 55 (`.FIT` 1 Hz GPS + Heart Rate, `.GPX` fallback)  
> **Arsitektur**: Offline-First On-Device Processing (Flutter + SQLite) + Multi-Device Cloud Sync (Supabase)

---

## 1. Visi & Cakupan Produk

**Havfc** adalah aplikasi mobile personal untuk memantau, memetakan, dan mengevaluasi performa bermain sepak bola menggunakan data telemetri dari jam tangan GPS **Garmin Forerunner 55**. Seluruh pengolahan sinyal GPS, kalibrasi lapangan, komputasi zona kecepatan, *heatmap*, dan *match replay* 2D dilakukan **100% on-device** agar instan, akurat, dan berjalan offline di lapangan, lalu disinkronkan secara otomatis ke seluruh perangkat milik 1 akun pengguna melalui Supabase.

### Cakupan MVP (v1.0) — Single-Player
1. **Import & Parsing Lokal**: Import file `.FIT` (utama) dan `.GPX` (fallback) via File Picker atau OS Share Sheet.
2. **Metrik Fisik & Split Babak**: Total jarak, *top speed*, jumlah *sprint*, distribusi zona kecepatan, zona detak jantung (*heart rate*), *work rate* ($\text{m/menit}$), serta komparasi Babak 1 vs Babak 2.
3. **Venue Library & Kalibrasi Lapangan**: Dukungan multi-format (11v11, Mini Soccer 7v7/8v8, Futsal outdoor) dengan kalibrasi 4 titik sudut lapangan yang disimpan sekali dan otomatis dipakai ulang.
4. **Heatmap & 2D Match Replay**: Proyeksi koordinat GPS ke kanvas 2D (60–120 fps), *heatmap* berbasis *Kernel Density Estimation* (KDE), posisi rata-rata, dan pemutar ulang pergerakan berbasis *timeline*.
5. **Match Log & Tren Lintas Pertandingan**: Pencatatan konteks pertandingan (posisi main, skor, gol, assist, rating pribadi, catatan) dan grafik tren performa dari waktu ke waktu.
6. **Multi-Device Sync (1 Akun)**: Sinkronisasi data match, venue, dan file `.FIT` terkompresi lintas Android & iOS.

### Ditunda ke v2.0 (Out of Scope v1)
- Ekspor *Shareable Match Card* (PNG / Instagram Story).
- Integrasi *auto-sync* OAuth Strava / Garmin Connect API.
- Mode *multi-player* / komparasi rekan setim.

---

## 2. Tech Stack & Arsitektur Sistem

| Lapisan | Teknologi | Alasan Pemilihan |
| :--- | :--- | :--- |
| **Framework UI** | **Flutter (Dart)** | Kompilasi native ARM AOT, ringan di RAM/CPU, satu codebase untuk Android & iOS. |
| **2D Canvas & Grafik** | `CustomPainter` + `fl_chart` | Rendering *heatmap* dan *match replay* mulus 60–120 fps tanpa *overhead* JS bridge. |
| **State Management** | **Riverpod** | *Compile-safe*, modular, mudah diuji, dan ideal untuk aliran data asinkron lokal + cloud. |
| **Local Database** | **SQLite (`drift`)** | *Offline-first*, *type-safe* Dart SQL, mendukung relasi dan query analitik cepat. |
| **Parsing Telemetri** | `fit_tool` / custom `.FIT` binary parser + `xml` (`.GPX`) | Membaca pesan `record` dan `lap` mentah 1 Hz dari Garmin Forerunner 55 secara akurat. |
| **Cloud Sync & Auth** | **Supabase** (Auth, PostgreSQL, Storage) | Sinkronisasi 1 akun lintas perangkat tanpa membangun backend server kustom. |
| **Build & CI/CD** | Android lokal + **Codemagic / GitHub Actions** | Dev/test harian di Android; build `.ipa` iOS otomatis via cloud macOS runner. |

### Alur Data (Offline-First Pipeline)
```text
[.FIT / .GPX File]
       │
       ▼ (Dart Isolate — Background Thread)
[1. Binary Parser] ──► Ekstrak timestamp, lat, lon, speed, heart_rate, cadence, laps
       │
       ▼
[2. Signal Cleaning] ──► Buang GPS outlier (> 11.5 m/s / ~41.4 km/jam), Savitzky-Golay / EMA smoothing
       │
       ▼
[3. Pitch Projection] ──► Cocokkan dengan Venue Library (atau kalibrasi manual 4 sudut) via Homografi 2D
       │
       ▼
[4. Analytics Engine] ──► Hitung zona kecepatan, sprint, HR zones, work rate, split babak, grid KDE heatmap
       │
       ▼
[5. Local SQLite (Drift)] ──► Simpan metadata match, summary metrics, dan trackpoints terkompresi
       │
       ▼ (Background Sync Queue saat online)
[6. Supabase Cloud] ──► Upsert metadata ke PostgreSQL + upload file .FIT gzipped ke Supabase Storage
```

---

## 3. Spesifikasi Algoritma & Pengolahan Data

Semua pemrosesan dijalankan di dalam **Dart `Isolate`** agar UI thread tidak pernah *jank*.

### 3.1 Pembersihan Sinyal GPS (Garmin Forerunner 55 — 1 Hz)
- **Konversi Semicircle (`.FIT`)**: Koordinat Garmin disimpan dalam *semicircles*, dikonversi ke derajat desimal dengan:
  $$\text{degrees} = \text{semicircles} \times \frac{180}{2^{31}}$$
- **Outlier Rejection**: Titik dengan kecepatan sesaat $v > 11.5\text{ m/s}$ atau lompatan jarak $> 15\text{ m}$ dalam 1 detik diinterpolasi linear dari titik sebelum dan sesudahnya.
- **Smoothing**: Terapkan *Exponential Moving Average* (EMA) ringan ($\alpha = 0.35$) pada kecepatan untuk menghilangkan *jitter* GPS tanpa memotong puncak *sprint*.

### 3.2 Proyeksi Lapangan (2D Homography)
- Setiap **Venue** menyimpan 4 titik koordinat GPS sudut lapangan: $(TL, TR, BR, BL)$ serta dimensi standar format lapangan (mis. 11v11: $105 \times 68\text{ m}$, Mini Soccer: $50 \times 30\text{ m}$, Futsal: $40 \times 20\text{ m}$).
- Hitung matriks transformasi homografi $H$ ($3 \times 3$) yang memetakan koordinat $(lat, lon)$ ke koordinat lokal kanvas ternormalisasi $x \in [0, 1], y \in [0, 1]$.
- **Auto-Venue Detection**: Saat file baru diimpor, hitung *centroid* GPS sesi. Jika jarak *centroid* berada dalam radius $< 150\text{ m}$ dari salah satu Venue tersimpan, otomatis terapkan kalibrasi Venue tersebut.

### 3.3 Zona Kecepatan & Deteksi Sprint
Klasifikasi berbasis standar analitik sepak bola (dapat disesuaikan di pengaturan pengguna):
- **Walking**: $< 7.0\text{ km/jam}$
- **Jogging**: $7.0 - 14.3\text{ km/jam}$
- **Running**: $14.4 - 19.7\text{ km/jam}$
- **High-Speed Running (HSR)**: $19.8 - 25.1\text{ km/jam}$
- **Sprint**: $\ge 25.2\text{ km/jam}$ (atau ambang kustom pengguna, mis. $\ge 21.0\text{ km/jam}$ untuk amatir/mini soccer) yang bertahan minimal **1.5 detik**.

### 3.4 Split Babak & Stamina
- Gunakan penanda *Lap* dari Garmin jika pengguna menekan tombol *Lap* saat jeda babak.
- Jika tidak ada penanda *Lap*, sediakan **Manual Split Slider** di UI untuk menentukan menit mulai Babak 1, jeda *half-time*, dan mulai Babak 2 (secara otomatis membuang periode diam saat *half-time* dari perhitungan *work rate*).
- **Work Rate**: $\text{Total Jarak (m)} / \text{Durasi Aktif (menit)}$.
- **Stamina Drop**: Persentase perubahan *work rate* dan *HSR distance* antara Babak 1 dan Babak 2.

### 3.5 Heatmap (KDE Grid)
- Petakan seluruh titik $(x, y) \in [0, 1]$ ke grid resolusi $60 \times 40$.
- Terapkan *Gaussian Kernel* ($\sigma = 1.8$ sel) untuk menghasilkan peta densitas yang halus, lalu normalisasi nilai ke $[0, 1]$ untuk pewarnaan gradien di `CustomPainter`.

---

## 4. Skema Database (SQLite Lokal & Supabase PostgreSQL)

Menggunakan UUID v4 untuk seluruh *primary key* dan kolom `updated_at` / `deleted_at` (*soft delete*) agar sinkronisasi dua arah bebas konflik (*Last-Write-Wins*).

### Tabel `venues`
| Kolom | Tipe | Keterangan |
| :--- | :--- | :--- |
| `id` | `UUID (PK)` | ID unik venue |
| `user_id` | `UUID` | Pemilik akun (RLS Supabase) |
| `name` | `TEXT` | Nama lapangan (mis. "Lapangan Merdeka") |
| `format` | `TEXT` | `11v11`, `mini_soccer`, `futsal` |
| `length_m` | `REAL` | Panjang lapangan (meter) |
| `width_m` | `REAL` | Lebar lapangan (meter) |
| `corners_json` | `TEXT` | JSON 4 koordinat sudut `[TL, TR, BR, BL]` |
| `center_lat`, `center_lon` | `REAL` | Titik tengah untuk *auto-detection* |
| `updated_at` | `TIMESTAMP` | Timestamp sinkronisasi |

### Tabel `matches`
| Kolom | Tipe | Keterangan |
| :--- | :--- | :--- |
| `id` | `UUID (PK)` | ID unik pertandingan |
| `user_id` | `UUID` | Pemilik akun |
| `venue_id` | `UUID (FK)` | Relasi ke `venues` (nullable jika belum dikalibrasi) |
| `played_at` | `TIMESTAMP` | Waktu mulai pertandingan dari `.FIT` |
| `title` | `TEXT` | Judul match (mis. "Fun Football Sabtu") |
| `position` | `TEXT` | Posisi bermain (mis. `CM`, `RW`, `CB`) |
| `score_for`, `score_against` | `INT` | Skor tim vs lawan |
| `goals`, `assists` | `INT` | Kontribusi pribadi |
| `notes` | `TEXT` | Catatan evaluasi mandiri |
| `duration_sec` | `INT` | Durasi aktif bermain |
| `half_split_json` | `TEXT` | Batas detik Babak 1 & Babak 2 |
| `total_distance_m` | `REAL` | Total jarak tempuh (meter) |
| `top_speed_kmh` | `REAL` | Kecepatan puncak |
| `sprint_count` | `INT` | Jumlah sprint |
| `avg_hr`, `max_hr` | `INT` | Detak jantung rata-rata & maksimum |
| `work_rate_mpm` | `REAL` | Meter per menit |
| `metrics_json` | `TEXT` | Detail zona kecepatan, zona HR, split babak |
| `raw_file_path` | `TEXT` | Path file `.FIT.gz` di lokal & Supabase Storage |
| `sync_status` | `TEXT` | `synced`, `pending_upload`, `pending_delete` |
| `updated_at` | `TIMESTAMP` | Timestamp sinkronisasi |

> **Catatan Penyimpanan Trackpoints**: Untuk menjaga database tetap ringan, ribuan titik GPS per match tidak disimpan sebagai baris terpisah di PostgreSQL. Titik mentah disimpan di file `.FIT.gz` (Supabase Storage) dan di-cache secara lokal di SQLite/file biner lokal saat match dibuka.

---

## 5. Desain Visual & UX (HAV LABS — Warm Organic Minimalism)

### Palet Warna
- **Background Utama**: `#F7F5F0` (*Warm Alabaster*)
- **Surface / Card**: `#FFFFFF` dengan border halus `1px solid #E8E4DC`
- **Primary Ink**: `#1E252E` (*Deep Charcoal*)
- **Secondary Ink**: `#5C6672` (*Muted Slate*)
- **Accent / Pitch Base**: `#8FB28B` (*Muted Sage*)
- **Pitch Lines**: `#F7F5F0` (opacity 85%)
- **Heatmap Gradient**: Transparan $\rightarrow$ `#8FB28B` (rendah) $\rightarrow$ `#E9C46A` (sedang) $\rightarrow$ `#E76F51` (tinggi) $\rightarrow$ `#B83B2A` (puncak)

### Tipografi
- **Heading & Angka Metrik Besar**: `Plus Jakarta Sans` (SemiBold / Bold, `tabular-nums` aktif agar angka *replay* dan statistik sejajar rapi).
- **Body & Label**: `Inter` (Regular / Medium).

### Navigasi Utama (Bottom Navigation — 4 Tab)
1. **Home (Overview)**: Ringkasan performa bulan ini, tren *work rate* & jarak tempuh, dan daftar pertandingan terbaru + tombol cepat `+ Import .FIT`.
2. **Matches**: Daftar seluruh riwayat pertandingan dengan filter format lapangan/posisi. Ketuk match untuk membuka **Match Detail** (tab: *Overview & Splits*, *Heatmap*, *2D Replay*).
3. **Venues**: Daftar lapangan tersimpan + alur kalibrasi 4 sudut di atas peta satelit (`flutter_map` + tile satelit) atau mode *drag-overlay* di atas jejak GPS.
4. **Profile & Sync**: Pengaturan akun Supabase, status sinkronisasi, ambang batas zona kecepatan & *Max HR* pribadi, serta ekspor/backup data.

---

## 6. Struktur Folder Proyek (Flutter)

```text
lib/
├── core/
│   ├── theme/              # Palet HAV LABS, tipografi, komponen UI dasar
│   ├── constants/          # Default zona kecepatan, dimensi lapangan
│   └── utils/              # Haversine, homografi 2D, KDE, EMA smoothing
├── data/
│   ├── local/              # Drift SQLite database, DAOs, local file cache
│   ├── remote/             # Supabase client, sync engine, storage service
│   └── parsers/            # FIT binary parser & GPX XML parser (Isolate-ready)
├── domain/
│   ├── models/             # Match, Venue, TrackPoint, MatchMetrics
│   └── services/           # AnalyticsEngine, PitchCalibrator
├── features/
│   ├── home/               # Dashboard & trend charts
│   ├── import_match/       # File picker, auto-venue detect, match metadata form
│   ├── match_detail/       # Metrics, half splits, KDE Heatmap, 2D Match Replay
│   ├── venues/             # Venue Library & 4-corner calibration tool
│   └── profile/            # Auth Supabase, sync status, HR/speed thresholds
└── main.dart
```

---

## 7. Rencana Eksekusi Bertahap (Untuk OpenCode Agent)

1. **Phase 1 — Foundation & Local DB**: Inisialisasi proyek Flutter, tema *Warm Organic Minimalism*, konfigurasi Riverpod, dan skema Drift SQLite (`venues`, `matches`).
2. **Phase 2 — Telemetry Engine**: Implementasi parser `.FIT` & `.GPX` di dalam *Isolate*, *GPS outlier filtering*, kalkulasi zona kecepatan/HR, deteksi *sprint*, dan unit test dengan sampel file Garmin Forerunner 55.
3. **Phase 3 — Pitch Calibration & 2D Canvas**: Bangun *Venue Library*, algoritma homografi 4 sudut, *renderer* lapangan + KDE *Heatmap* (`CustomPainter`), dan pemutar *2D Match Replay* dengan *scrubber* kecepatan (1x, 2x, 5x, 10x).
4. **Phase 4 — Match Log & Trends**: Halaman Home, grafik tren lintas pertandingan (`fl_chart`), input metadata match (skor, gol/assist, posisi), dan *Manual Half-Time Split Slider*.
5. **Phase 5 — Supabase Sync & Cross-Platform Polish**: Integrasi Supabase Auth + PostgreSQL + Storage (*offline-first sync queue*), uji coba di perangkat Android, dan konfigurasi workflow Codemagic/GitHub Actions untuk build iOS.