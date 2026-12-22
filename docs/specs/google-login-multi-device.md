# Google Login & Multi-Device DB

Login opsional pada Android dan iOS. Windows memakai akun lokal. Impor, edit, dan hapus tetap menulis SQLite terlebih dahulu.

## Kontrak Riverpod

- `accountProvider` menghasilkan `AsyncValue<AccountState>`. `AccountState` membawa `googleAvailable`, `userId`, `email`, `displayName`, dan `avatarUrl`. Akun offline memakai ID `local`.
- `accountProvider.notifier.signInWithGoogle()` mengaktifkan akun dan memicu sync. Pembatalan mengembalikan state sebelumnya.
- `accountProvider.notifier.pendingChanges()` menghitung perubahan akun yang belum tersinkron (termasuk penghapusan). `signOut(discardPending: false)` menolak logout bila perubahan masih ada. Sula meminta konfirmasi sebelum memanggil ulang dengan `discardPending: true`.
- `syncControllerProvider` menyediakan loading, `SyncReport(pushed, pulled)`, dan error. `syncNow()` dapat diulang. Login, resume dengan jeda minimum lima menit, dan CRUD memicu percobaan sinkronisasi.
- `loadCache(repo, matchId)` memuat cache lokal atau mengunduh raw dan membangun kembali titik dan KDE. Jika belum tersedia saat offline, detail tetap dapat menampilkan metrik SQLite. `repo.venueById(id)` untuk lookup venue aktif. Widget memakai provider/repository untuk data dan berkas.
- `AccountFailureCode` mencakup `unavailable`, `authentication`, `pendingChanges`, dan `logout`. UI menampilkan pesan lokal sesuai kode dan dapat membaca error sync secara terpisah.

## Penyimpanan dan konflik

Drift v3 menambah `UserProfiles` dan status sync venue. Login mengklaim data `local` secara transaksional ke UID Supabase. Status antrean adalah `pending_upload`, `pending_delete`, atau `synced`. Logout lokal menghapus data akun pada perangkat, file raw/cache dan cursor akun. Penghapusan cloud permanen di luar fase ini.

Supabase menyimpan `profiles`, `venues`, dan `matches` dengan RLS per UID. `modified_at` menyimpan waktu perubahan asli dan dipakai pada last-write-wins (seri dimenangkan cloud). Perangkat perlu waktu sistem yang akurat. `updated_at` ditetapkan server. Cursor inklusif per akun dan tabel berasal dari `updated_at` server. Tombstone ikut tersinkron.

Bucket `fit-files` privat. Objek gzip berada di `<user_id>/matches/<match_id>/<match_id>.<fit|gpx>.gz`. Baris match dibuat terlihat setelah upload raw berhasil. Data raw bersifat tetap per match.

## Setup dan manifest

- Dependensi yang disetujui oleh scope tiket ini: `google_sign_in ^7.2.0`. Supabase, Riverpod, dan Drift memakai dependensi yang sudah ada.
- Terapkan migrasi Supabase sebelum rilis, aktifkan provider Google, lalu daftarkan OAuth client web sebagai server client ID. Aktifkan client ID iOS yang relevan di Supabase. Simpan Google client secret hanya pada konfigurasi Supabase.
- Tambahkan `--dart-define=SUPABASE_URL=… --dart-define=SUPABASE_ANON_KEY=… --dart-define=GOOGLE_WEB_CLIENT_ID=…`. Pakai publishable/anon key. Android memerlukan OAuth client Android untuk application ID dan fingerprint sertifikat build.
- iOS menerima `--dart-define=GOOGLE_IOS_CLIENT_ID=…` atau Xcode build setting dengan nama yang sama sebagai fallback. Set Xcode build setting `GOOGLE_REVERSED_CLIENT_ID` ke reversed client ID iOS untuk callback, lewat konfigurasi build lokal.
- Android memakai izin INTERNET yang sudah ada. Info.plist hanya menambah GIDClientID dan callback URL scheme, tanpa izin runtime baru. Pando memeriksa plist dan alur callback pada perangkat. Signing dan keystore dikelola terpisah.

Rujukan: [Google Sign-In](https://pub.dev/packages/google_sign_in), [setup iOS](https://pub.dev/packages/google_sign_in_ios), [Supabase signInWithIdToken](https://supabase.com/docs/reference/dart/auth-signinwithidtoken).
