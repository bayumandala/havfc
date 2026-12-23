# Sinkronisasi Garmin Personal API

## Ringkasan & Cakupan

Fitur ini memungkinkan pengguna menghubungkan akun Garmin Connect pribadi ke Havfc menggunakan **Garmin Personal API Key** (BYOK / *Bring Your Own Key*) tanpa backend, tanpa langganan berbayar, dan tanpa dependensi package baru.

Alur pengguna:
1. Pengguna membuat *Personal API Key* di Garmin Connect Web lalu memasukkannya di halaman Profile Havfc.
2. Havfc mengambil daftar seluruh aktivitas Garmin terbaru.
3. Aktivitas yang sudah pernah diimport ke Havfc ditandai dengan badge **Sudah diimport** agar tidak terjadi duplikasi.
4. Pengguna memilih secara manual (multi-select) aktivitas mana saja yang ingin diimport sebagai match sepakbola.
5. Havfc mengunduh arsip `.FIT` asli dari Garmin, mengekstrak file `.FIT`, lalu memprosesnya melalui `MatchPipeline` yang sudah ada (GPS + heart rate utuh, deteksi venue otomatis).

## Kontrak Model & State

Berkas: `lib/domain/models/garmin_sync.dart`

### `GarminActivitySummary`
| Field | Tipe | Keterangan |
| --- | --- | --- |
| `activityId` | `String` | ID unik aktivitas dari Garmin (mis. `"123456789"`). |
| `name` | `String` | Nama aktivitas dari Garmin (fallback: `"Aktivitas Garmin"`). |
| `sportType` | `String` | Tipe olahraga (mis. `"soccer"`, `"running"`, `"other"`). |
| `startTimeUtc` | `DateTime` | Waktu mulai aktivitas dalam UTC. |
| `durationSec` | `int` | Durasi aktivitas dalam detik. |
| `distanceM` | `double` | Total jarak dalam meter. |
| `avgHr` | `int?` | Rata-rata detak jantung jika tersedia. |
| `alreadyImported` | `bool` | `true` jika `'garmin:$activityId'` sudah ada pada `Matches` aktif. |

### `GarminSyncStatus`
| Nilai | Makna |
| --- | --- |
| `disconnected` | Belum ada API key tersimpan. |
| `idle` | API key tersimpan; siap memuat atau menampilkan daftar aktivitas. |
| `loadingList` | Sedang memuat daftar aktivitas (awal atau pagination). |
| `importing` | Sedang mengunduh dan memproses aktivitas terpilih. |
| `error` | Validasi key, pemuatan daftar, atau import gagal. |

### `GarminSyncError`
`invalidKey`, `networkFailed`, `rateLimited`, `emptyArchive`, `parseFailed`, `browserUnavailable`.

### `GarminSyncState`
Menyediakan `status`, `hasApiKey`, `activities`, `selectedIds` (`Set<String>`), `hasMore` (`bool`), `importDone` (`int`), `importTotal` (`int`), `lastImportedCount` (`int?`), `lastFailedCount` (`int?`), dan `error` (`GarminSyncError?`).

## Kontrak Provider

Berkas: `lib/providers.dart`

Amati `garminSyncProvider` (`NotifierProvider<GarminSyncNotifier, GarminSyncState>`) dan panggil aksi melalui `.notifier`.

| Aksi | Perilaku |
| --- | --- |
| `Future<bool> connect(String apiKey)` | Trim input; tolak jika kosong (`invalidKey`). Tukar key menjadi Bearer token untuk verifikasi. Jika valid, simpan key ke `SharedPreferences`, set `hasApiKey = true`, dan muat daftar aktivitas awal. |
| `Future<void> disconnect()` | Hapus key dari `SharedPreferences`, bersihkan token in-memory, reset state ke `disconnected`. |
| `Future<void> refreshActivities({int limit = 30})` | Muat ulang daftar aktivitas dari `start = 0`, cocokkan `alreadyImported` terhadap `HavfcRepository.importedExternalIds()`. |
| `Future<void> loadMore({int limit = 30})` | Ambil halaman berikutnya (`start = activities.length`) dan gabungkan tanpa duplikasi `activityId`. |
| `void toggleSelection(String activityId)` | Toggle pilihan untuk aktivitas yang `alreadyImported == false`. |
| `void clearSelection()` | Kosongkan `selectedIds`. |
| `Future<void> importSelected()` | Unduh dan proses tiap `activityId` terpilih secara berurutan melalui `MatchPipeline`. Update `importDone`/`importTotal` per item. Jika satu item gagal, lanjutkan item berikutnya dan laporkan `lastImportedCount` & `lastFailedCount`. Setelah selesai, perbarui status `alreadyImported`. |
| `Future<void> openGarminKeyPage()` | Buka halaman Garmin Connect Web di browser eksternal via `url_launcher`. |

## Kontrak API Garmin Personal

Berkas: `lib/data/remote/garmin_personal_service.dart`

- **HTTP Client:** Gunakan `dart:io` `HttpClient` (selaras dengan `AppUpdateService`), timeout 30 detik, wajib HTTPS.
- **Base URL:** `https://personal.connectapi.garmin.com`
- **Token Exchange:**
  - `POST /personalapitoken-service/personal-api/personal-api-key/token`
  - Header: `Authorization: ApiKey <personal_api_key>`
  - Simpan Bearer access token **hanya di memori** (RAM). Refresh otomatis satu kali jika request data mengembalikan HTTP `401`.
  - HTTP `401`/`403` saat token exchange dipetakan ke `GarminSyncError.invalidKey`.
  - HTTP `429` dipetakan ke `GarminSyncError.rateLimited`.
- **Daftar Aktivitas:**
  - `GET /activitylist-service/activities/search/activities?start=<n>&limit=<m>`
  - Header: `Authorization: Bearer <access_token>`
- **Unduh File `.FIT`:**
  - `GET /download-service/files/activity/<activityId>`
  - Header: `Authorization: Bearer <access_token>`
  - Batas ukuran respons maksimal 25 MB (`25_000_000` byte).
  - Jika byte diawali magic header ZIP (`0x50 0x4B`), ekstrak entri `.fit` pertama menggunakan `ZipDecoder` dari package `archive`. Jika tidak, perlakukan langsung sebagai bytes `.fit`.
  - Jika arsip tidak mengandung file `.fit`, lempar `GarminSyncError.emptyArchive`.

## Skema Database & Deteksi Duplikat

Berkas: `lib/data/local/database.dart`, `lib/data/repository.dart`, `lib/data/remote/sync_engine.dart`, `supabase/migrations/`

- **Drift (`schemaVersion` 3 -> 4):**
  - Tambahkan kolom nullable `TextColumn get externalId => text().nullable()();` pada tabel `Matches`.
  - Migrasi `if (from < 4) await m.addColumn(matches, matches.externalId);`.
  - Format nilai: `'garmin:<activityId>'` (siap untuk sumber lain di masa depan).
- **Repository:**
  - Tambahkan parameter opsional `String? externalId` pada `HavfcRepository.saveImportedMatch(...)` dan `MatchPipeline.save(...)`.
  - Tambahkan `Future<Set<String>> importedExternalIds()` yang mengembalikan seluruh `externalId` non-null dari `Matches` milik `activeUserId` dengan `deletedAt.isNull()`.
  - Jika pengguna menghapus match hasil import Garmin (`deletedAt != null`), aktivitas tersebut otomatis tersedia lagi untuk diimport ulang.
- **Supabase Sync (opsional multi-device):**
  - Migrasi SQL: `ALTER TABLE matches ADD COLUMN IF NOT EXISTS external_id TEXT;`.
  - Petakan `external_id` pada `SyncEngine` (`_matchRow` dan pull merge) agar badge **Sudah diimport** konsisten lintas perangkat.

## Keamanan & Lifecycle

- `garmin_personal_api_key` disimpan lokal di `SharedPreferences` (app-private storage). Key **tidak pernah** dikirim ke Supabase, tidak ditulis ke log, dan tidak ditampilkan ulang dalam bentuk teks penuh setelah tersimpan.
- Saat `AccountController._finishLogout()` dijalankan, hapus juga `garmin_personal_api_key` dan reset `garminSyncProvider` agar key tidak tertinggal untuk akun lain di perangkat yang sama.
- Gunakan `flutter_secure_storage` / Android Keystore sebagai peningkatan keamanan opsional di fase berikutnya jika disetujui untuk menambah package.

## Kontrak UI

Berkas: `lib/features/profile/profile_screen.dart`, `lib/features/garmin_sync/garmin_activities_screen.dart`

- **ProfileScreen (Kartu Garmin Connect):**
  - Saat `disconnected`: tombol **Hubungkan Garmin** membuka bottom sheet / dialog input Personal API Key (dengan `obscureText`, penanganan keyboard overlay, dan tautan **Buka Garmin Connect Web**).
  - Saat terhubung: status terhubung, tombol **Pilih & Import Aktivitas** (navigasi ke `GarminActivitiesScreen`), dan tombol **Putuskan** dengan dialog konfirmasi.
- **GarminActivitiesScreen:**
  - Bungkus dengan `SafeArea`, patuhi token `HavColors` dan touch target minimal `48x48dp`.
  - Tangani 4 state: `loading`, `empty`, `error` (dengan tombol **Coba lagi**), dan `data`.
  - Tampilkan seluruh aktivitas terbaru dengan info: nama aktivitas, tanggal/jam lokal, tipe olahraga, durasi, jarak, dan avg HR (jika ada).
  - Aktivitas dengan `alreadyImported == true` menampilkan badge **Sudah diimport** dan tidak dapat dicentang.
  - Aktivitas lain memiliki checkbox untuk pemilihan manual.
  - Bar aksi bawah (thumb zone): tombol **Import (N)** yang menampilkan indikator progres (`importDone / importTotal`) selama proses berjalan.

## Dependensi & Verifikasi

- **Dependensi baru:** Tidak ada. Gunakan package yang sudah terpasang (`archive`, `fit_tool`, `url_launcher`, `shared_preferences`, `drift`).
- **Perintah verifikasi:**
  - `dart run build_runner build`
  - `flutter analyze`
  - `dart format --output=none --set-exit-if-changed lib test`
  - `flutter test`
