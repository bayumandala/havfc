# AGENTS.md — Konteks Proyek Mobile (Flutter)

## 1. Identitas & Target Platform
- **Nama Proyek:** `Havfc`
- **Platform:** `Mobile (Flutter — Target utama Android, kompatibel iOS; tersedia target Windows)`
- **Arsitektur & State:** `Feature-first + Clean Layering (core/domain/data/features) + Riverpod (flutter_riverpod), Drift (SQLite), dan sinkronisasi opsional Supabase`, offline-first
- **Root Repo:** `E:\02_workspace\havfc`

## 2. Peta Kepemilikan Direktori (Wajib Dipatuhi Squad)
- **Flop (Orchestrator):** `PLAN.md`, `TASKS.md`, `docs/handoff/`
- **Bing (Core/Platform/Contract):**
  - `docs/specs/`, `docs/havfc_product_technical_design_spec.md` (kontrak model, repository, state/provider, permission)
  - `lib/core/constants/`, `lib/core/utils/`, `lib/domain/`, `lib/data/`, `lib/providers.dart`, `lib/main.dart`, `supabase/migrations/` (logic bisnis, parser `.FIT`/`.GPX`, Drift SQLite, sinkronisasi Supabase, Riverpod providers)
  - `android/`, `ios/`, `windows/`, `pubspec.yaml` (konfigurasi native, Gradle, manifest, dependency)
- **Sula (UI/UX/Frontend):**
  - `lib/features/` (layar & widget UI), `lib/core/theme/` (`app_theme.dart`, `widgets.dart`), `lib/app.dart`, `assets/`
- **Pando (QA/Review/Release):**
  - `test/`, `integration_test/`, `docs/reviews/`, `CHANGELOG.md` (read-only pada seluruh kode produksi)

## 3. Design System & Ergonomi Mobile
Gunakan token tema dari `lib/core/theme/app_theme.dart` dan `lib/core/constants/palette.dart` (`HavColors`) secara konsisten (jangan *hardcode* warna/ukuran langsung di widget):
- **Gaya Visual:** Warm Organic Minimalism (bersih, ringan, ramah dibaca di dalam maupun luar ruangan)
- **Palet Warna (`HavColors`):**
  - Background utama: `#F7F5F0` (`background`) / Surface `#FFFFFF` (`surface`)
  - Border / Divider: `#E8E4DC` (`border`) / Border Strong `#878D8A` (`borderStrong`)
  - Teks & Elemen Primer: `#1E252E` (`ink`) / Sekunder `#646E7A` (`inkSecondary`)
  - Aksen Utama: `#8FB28B` (`sage`) / Positive Ink `#2F5D3A` (`positiveInk`) / Pitch Line `#D9F7F5F0` (`pitchLine`)
  - Heatmap Gradient: Low `#8FB28B` (`heatLow`), Mid `#E9C46A` (`heatMid`), High `#E76F51` (`heatHigh`), Peak `#B83B2A` (`heatPeak`)
- **Tipografi:** Heading `Plus Jakarta Sans` (`fontFeatures: [FontFeature.tabularFigures()]` untuk angka/statistik), Body & UI `Inter` (aset lokal di `assets/fonts/`)
- **Aturan Ergonomi Mobile:**
  - Wajib bungkus layar dengan `SafeArea` agar aman dari *notch*, *status bar*, dan *gesture bar*.
  - Ukuran *touch target* interaktif minimal `48x48dp`; tempatkan aksi utama di zona jangkauan ibu jari (*thumb zone*).
  - Tangani *keyboard overlay* pada form (`SingleChildScrollView` / `resizeToAvoidBottomInset`) dan cegah *pixel overflow* pada layar sempit (360dp width) maupun font scaling besar.
  - Jaga performa 60/120fps: gunakan `const` constructor, hindari *rebuild* seluruh halaman, dan pastikan semua `TextEditingController` / `AnimationController` / `StreamSubscription` di-`dispose()`.
  - Setiap layar dinamis wajib menangani 4 state: `loading`, `empty`, `error`, dan `data`.

## 4. Kontrak Arsitektur & Platform Native
- **Contract-First:** Fitur baru wajib memiliki `docs/specs/<fitur>.md` yang merinci model, state enum/sealed class, dan error handling sebelum Sula membangun layar.
- **Pemisahan Layer Ketat:** Widget di `lib/features/` dilarang mengakses Drift/SQLite, filesystem, atau plugin native secara langsung; wajib melalui repository/provider di `lib/providers.dart` atau service buatan Bing.
- **Runtime Permissions & Lifecycle:** Setiap izin sensitif (storage/file picker, lokasi/GPS untuk kalibrasi venue, galeri/media untuk Match Recap) wajib punya alur *graceful denial* (pesan jelas + opsi buka Settings) dan menangani state `paused`/`resumed` tanpa *crash*.
- **Manifest Hygiene:** Penambahan permission di `AndroidManifest.xml` atau `Info.plist` wajib dicatat di spec dan diaudit Pando.

## 5. Perintah Verifikasi Baku (Wajib Dipakai Bing, Sula & Pando)
- **Ambil Dependensi:** `flutter pub get`
- **Code Generation (Drift):** `dart run build_runner build`
- **Static Analysis:** `flutter analyze`
- **Format Check:** `dart format --output=none --set-exit-if-changed lib test`
- **Unit & Widget Test:** `flutter test`
- **Run / Build Debug Check:** `flutter build apk --debug --dart-define-from-file=dart_defines.local.json` *(WAJIB sertakan `--dart-define-from-file=dart_defines.local.json` di setiap `flutter run` maupun `flutter build` Android/iOS selama file lokal tersebut ada di root repo — JANGAN pernah build polos tanpa flag ini karena Google Sign-In & Supabase sync akan otomatis nonaktif)*
- **Build Release Artifact (Khusus Tiket Release):** `flutter build apk --release --dart-define-from-file=dart_defines.local.json` *(atau `flutter build appbundle --release --dart-define-from-file=dart_defines.local.json`; di CI wajib sertakan ke-3 `--dart-define`: `SUPABASE_URL`, `SUPABASE_ANON_KEY`, `GOOGLE_WEB_CLIENT_ID`)*

## 6. Batasan Tambahan Repo
- Dilarang menambah package baru di `pubspec.yaml` tanpa persetujuan di spec/tiket Flop.
- Jangan memodifikasi file signing/keystore (`key.properties`, `*.jks`), meng-hardcode kredensial Supabase di kode sumber, atau men-commit file hasil build (`build/`).
- **Anti-Regresi Build Android:** Jangan pernah men-commit `dart_defines.local.json` (harus tetap di `.gitignore`), jangan menghapus keep-rule `GeneratedPluginRegistrant` di `android/app/proguard-rules.pro`, dan jika `dart_defines.local.json` tidak ditemukan saat build lokal untuk perangkat/rilis, beri peringatan ke user sebelum melanjutkan agar tidak diam-diam menghasilkan build offline-only.