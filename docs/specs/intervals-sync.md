# Sinkronisasi Intervals.icu (Huawei & Multi-Brand)

## Ringkasan & Cakupan

Fitur ini memungkinkan pengguna jam Huawei (serta Coros, Suunto, Polar, Wahoo, dan perangkat lain yang terhubung ke Intervals.icu) mengimpor aktivitas ke Havfc secara gratis menggunakan **Intervals.icu Personal API Key** (BYOK / *Bring Your Own Key*) tanpa backend, tanpa langganan berbayar, dan tanpa dependensi package baru.

Alur pengguna:
1. Pengguna menghubungkan **Huawei Health** ke akun gratis **Intervals.icu** (*Settings* → *Connections* → *Huawei Health*) dan memastikan **Health Service Kit** aktif di aplikasi Huawei Health.
2. Pengguna menyalin **API Key** pribadi dari *Intervals.icu* → *Settings* → *Developer Settings*, lalu memasukkannya di halaman Profile Havfc.
3. Havfc mengambil daftar aktivitas dalam jendela **90 hari terakhir**; tombol **Muat lebih banyak** mundur 90 hari sebelumnya secara bertahap (maksimal 3 tahun ke belakang).
4. Aktivitas yang sudah pernah diimpor ke Havfc ditandai badge **Sudah diimport** agar tidak duplikat.
5. Aktivitas yang berasal dari sinkronisasi Strava di Intervals.icu (diblokir kebijakan API Strava) ditandai badge **Sumber Strava** dan tidak dapat dicentang.
6. Pengguna memilih secara manual (multi-select) aktivitas yang ingin diimpor sebagai match sepakbola.
7. Havfc mengunduh file `.FIT` dari Intervals.icu (`/fit-file`, mengandung GPS + heart rate), mengekstrak bila terkompresi GZip, lalu memprosesnya melalui `MatchPipeline` yang sudah ada.

## Kontrak Model & State

Berkas: `lib/domain/models/intervals_sync.dart`

### `IntervalsActivitySummary`
| Field | Tipe | Keterangan |
| --- | --- | --- |
| `activityId` | `String` | ID unik aktivitas dari Intervals.icu (mis. `"i12345678"`). |
| `name` | `String` | Nama aktivitas (fallback: `"Aktivitas Intervals.icu"`). |
| `sportType` | `String` | Tipe olahraga (mis. `"Soccer"`, `"Run"`, `"Workout"`). |
| `startTimeUtc` | `DateTime` | Waktu mulai aktivitas dalam UTC (`start_date` / `start_date_local`). |
| `durationSec` | `int` | Durasi aktivitas dalam detik (`moving_time` fallback `elapsed_time`). |
| `distanceM` | `double` | Total jarak dalam meter (`distance`). |
| `avgHr` | `int?` | Rata-rata detak jantung jika tersedia (`average_heartrate`). |
| `source` | `String?` | Sumber perangkat/platform di Intervals.icu (mis. `"HUAWEI"`, `"GARMIN_CONNECT"`, `"STRAVA"`). |
| `alreadyImported` | `bool` | `true` jika `'intervals:$activityId'` sudah ada pada `Matches` aktif. |
| `apiRestricted` | `bool` | `true` jika `source == 'STRAVA'` (diblokir API Strava) atau stub tanpa detail. |

### `IntervalsSyncStatus`
| Nilai | Makna |
| --- | --- |
| `disconnected` | Belum ada API key tersimpan. |
| `idle` | API key tersimpan; siap memuat atau menampilkan daftar aktivitas. |
| `loadingList` | Sedang memuat daftar aktivitas (awal atau jendela 90 hari sebelumnya). |
| `importing` | Sedang mengunduh dan memproses aktivitas terpilih. |
| `error` | Validasi key, pemuatan daftar, atau import gagal. |

### `IntervalsSyncError`
`invalidKey`, `networkFailed`, `rateLimited`, `emptyFile`, `parseFailed`, `browserUnavailable`.

### `IntervalsSyncState`
Menyediakan `status`, `hasApiKey`, `activities`, `selectedIds` (`Set<String>`), `hasMore` (`bool`), `oldestLoadedDateUtc` (`DateTime?`), `importDone` (`int`), `importTotal` (`int`), `lastImportedCount` (`int?`), `lastFailedCount` (`int?`), dan `error` (`IntervalsSyncError?`).

## Kontrak Provider

Berkas: `lib/providers/intervals_sync_provider.dart` (diekspor melalui `lib/providers.dart`)

Amati `intervalsSyncProvider` (`NotifierProvider<IntervalsSyncNotifier, IntervalsSyncState>`) dan panggil aksi melalui `.notifier`.

| Aksi | Perilaku |
| --- | --- |
| `Future<bool> connect(String apiKey)` | Trim input; tolak jika kosong (`invalidKey`). Validasi key lewat `GET /api/v1/athlete/0`. Jika valid, simpan key ke `SharedPreferences` (`intervals_personal_api_key`), set `hasApiKey = true`, dan muat aktivitas 90 hari terakhir. |
| `Future<void> disconnect()` | Hapus key dari `SharedPreferences`, reset state ke `disconnected`. |
| `Future<void> refreshActivities()` | Muat ulang aktivitas 90 hari terakhir, cocokkan `alreadyImported` terhadap `HavfcRepository.importedExternalIds()`. |
| `Future<void> loadMore()` | Mundur 90 hari sebelum `oldestLoadedDateUtc` (hingga batas maksimal 1095 hari / 3 tahun), gabungkan tanpa duplikasi `activityId`, urut terbaru dulu. |
| `void toggleSelection(String activityId)` | Toggle pilihan hanya untuk aktivitas dengan `!alreadyImported && !apiRestricted`. |
| `Future<void> importSelected()` | Unduh `.fit` dan proses tiap `activityId` terpilih secara berurutan melalui `MatchPipeline`. Update `importDone`/`importTotal` per item. Jika satu item gagal, lanjutkan item berikutnya dan laporkan `lastImportedCount` & `lastFailedCount`. Setelah selesai, perbarui status `alreadyImported`. |
| `Future<void> openIntervalsSettingsPage()` | Buka `https://intervals.icu/settings` di browser eksternal via `url_launcher`. |

## Kontrak API Intervals.icu

Berkas: `lib/data/remote/intervals_service.dart`

- **HTTP Client:** Gunakan `dart:io` `HttpClient`, timeout 30 detik, wajib HTTPS (kecuali `allowInsecureLocalhost` untuk pengujian lokal).
- **Base URL:** `https://intervals.icu`
- **Autentikasi:** HTTP Basic Auth `Authorization: Basic base64('API_KEY:<personal_api_key>')`.
  - HTTP `401`/`403` dipetakan ke `IntervalsSyncError.invalidKey`.
  - HTTP `429` dipetakan ke `IntervalsSyncError.rateLimited`.
- **Validasi Key:**
  - `GET /api/v1/athlete/0`
- **Daftar Aktivitas (Jendela 90 Hari):**
  - `GET /api/v1/athlete/0/activities?oldest=YYYY-MM-DD&newest=YYYY-MM-DD&fields=id,name,type,start_date,start_date_local,moving_time,elapsed_time,distance,average_heartrate,source`
  - Urutkan hasil berdasarkan `startTimeUtc` menurun (terbaru dulu).
  - Aktivitas stub Strava (`source == 'STRAVA'` atau `_note` pembatasan Strava): jika tidak punya `name` maupun `start_date`, lewati; jika punya metadata dasar, tandai `apiRestricted = true`.
- **Unduh File `.FIT`:**
  - `GET /api/v1/activity/<activityId>/fit-file`
  - Batas ukuran respons maksimal 25 MB (`25_000_000` byte).
  - Jika respons kosong, lempar `IntervalsSyncError.emptyFile`.
  - Jika byte diawali magic header GZip (`0x1F 0x8B`), dekompresi menggunakan `GZipDecoder` dari package `archive`. Jika diawali ZIP (`0x50 0x4B`), ekstrak entri `.fit` pertama. Selain itu, perlakukan langsung sebagai bytes `.fit`.

## Skema Database & Deteksi Duplikat

Tidak ada migrasi database baru. Memanfaatkan kolom `Matches.externalId` (Drift v4) dan `matches.external_id` (Supabase `0004_match_external_id.sql`) yang sudah tersedia dengan format `'intervals:<activityId>'`.

## Keamanan & Lifecycle

- `intervals_personal_api_key` disimpan lokal di `SharedPreferences` (app-private storage). Key **tidak pernah** dikirim ke Supabase, tidak ditulis ke log, dan tidak ditampilkan ulang dalam bentuk teks penuh setelah tersimpan.
- Saat `AccountController._finishLogout()` dijalankan, hapus `intervals_personal_api_key` dan panggil `ref.invalidate(intervalsSyncProvider)`.

## Kontrak UI

Berkas: `lib/features/intervals_sync/intervals_activities_screen.dart`, dipasang di `lib/features/profile/profile_screen.dart`.

- **ProfileIntervalsCard (di bawah kartu Garmin Connect):**
  - Saat `disconnected`: tombol **Hubungkan Intervals.icu** membuka bottom sheet dengan panduan 3 langkah koneksi Huawei Health → Intervals.icu, input API Key (`obscureText`), dan tautan **Buka Intervals.icu**.
  - Saat terhubung: status terhubung, tombol **Pilih & Import Aktivitas** (navigasi ke `IntervalsActivitiesScreen`), dan tombol **Putuskan** dengan dialog konfirmasi.
- **IntervalsActivitiesScreen:**
  - Bungkus dengan `SafeArea`, patuhi token `HavColors`, `FontFeature.tabularFigures()`, dan touch target minimal `48x48dp`.
  - Tangani 4 state: `loading`, `empty`, `error` (dengan tombol **Coba lagi**), dan `data`.
  - Tampilkan nama aktivitas, tanggal/jam lokal, tipe olahraga, sumber perangkat (jika ada), durasi, jarak, dan avg HR (jika ada).
  - Aktivitas dengan `alreadyImported == true` menampilkan badge **Sudah diimport**; `apiRestricted == true` menampilkan badge **Diblokir Strava** — keduanya tidak dapat dicentang.
  - Tombol **Muat 90 hari sebelumnya** di bawah daftar untuk mundur per jendela 90 hari.
  - Bar aksi bawah (thumb zone): tombol **Import (N)** dengan indikator progres (`importDone / importTotal`).
