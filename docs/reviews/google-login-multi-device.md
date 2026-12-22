# QA Review — Google Login & Multi-Device DB (`havfc`)

- **Date:** 2026-12-22
- **Reviewer:** Pando (QA/QC)
- **Spec Ref:** `docs/specs/google-login-multi-device.md`, `AGENTS.md`
- **Verdict:** **PASS** (with 3 `[MINOR]` notes and explicit residual device/cloud risks)

## 1. Contract & Security Audit (Diff vs Spec)

| Area | Files Checked | Result | Notes |
| --- | --- | --- | --- |
| Account & Auth Contract | `lib/domain/models/account_state.dart`, `lib/providers.dart`, `lib/main.dart`, `lib/data/remote/supabase_service.dart` | PASS | `accountProvider`, `signInWithGoogle()`, `pendingChanges()`, `signOut(discardPending:)`, `AccountFailureCode` (`unavailable`, `authentication`, `pendingChanges`, `logout`) match spec; cancel restores prior state; logout clears session, files, SQLite rows, and sync cursors with crash-recovery key. |
| Sync & Lazy Cache Contract | `lib/data/remote/sync_engine.dart`, `lib/data/repository.dart`, `lib/data/local/match_store.dart`, `lib/providers.dart` | PASS | `syncControllerProvider.syncNow()` repeatable; `autoSync` triggered on login, app resume (>=5m throttle), and CRUD; `loadCache(repo, matchId)` falls back to lazy Storage download + isolate rebuild; `repo.venueById(id)` filters active user + non-deleted. |
| Drift Migration v2 -> v3 | `lib/data/local/database.dart`, `lib/data/local/database.g.dart` | PASS | `schemaVersion => 3`, adds `venues.syncStatus`, `venues.editTimestamp`, `matches.editTimestamp`, and `UserProfiles`; `database.g.dart` confirmed up-to-date via `build_runner`. |
| ProfileScreen UI (Sula) | `lib/features/profile/profile_screen.dart` | PASS | Email/password form removed; `SafeArea`, 48x48dp touch targets, localized `AccountFailureCode` banners, separate `Sinkronisasi` card, confirmation dialog before `signOut(discardPending: true)`. |
| SQL Migration & Storage (Static) | `supabase/migrations/0003_google_multidevice.sql` (vs `0001_init.sql`) | PASS | `profiles` RLS `(select auth.uid()) = user_id`, composite FK `matches_owned_venue_fk`, `havfc_stamp_sync_write()` (`set search_path = ''`, advisory lock, LWW tie won by cloud, server `updated_at`), `revoke delete` for tombstones, private `fit-files` bucket with strict `<user_id>/matches/<uuid>/<uuid>.(fit|gpx).gz` policy. |
| Credentials & Manifest Hygiene | `lib/data/remote/supabase_service.dart`, `ios/Runner/Info.plist`, `android/`, `pubspec.yaml` | PASS | `--dart-define` only (0 hardcoded secrets/URLs); `pubspec.yaml` adds only `google_sign_in: ^7.2.0`; `Info.plist` adds only `GIDClientID` and `CFBundleURLTypes` (`$(GOOGLE_REVERSED_CLIENT_ID)`); no signing/keystore files changed. |

## 2. Verification Commands & Real Output

| Command | Exit | Key Output |
| --- | --- | --- |
| `flutter pub get` | `0` | `Got dependencies!` |
| `dart run build_runner build` | `0` | `Built with build_runner/aot in 10s; wrote 51 outputs` (`source_gen:combining_builder: 1 same`) |
| `flutter analyze` (full) | `1` | 2 issues, both **pre-existing** in `lib/features/venues/venue_edit_screen.dart:158:9` & `:234:106` (`git diff HEAD` on that file is empty) |
| `flutter analyze <10 changed Dart files + test/google_login_multidevice_test.dart>` | `0` | `No issues found!` |
| `dart format --output=none --set-exit-if-changed lib test` (full) | `1` | 18 files changed, all **pre-existing** outside this feature's diff |
| `dart format --output=none --set-exit-if-changed <9 changed non-gen Dart files + test/google_login_multidevice_test.dart>` | `0` | `Formatted 10 files (0 changed)` |
| `flutter test` | `0` | `45/45 passed` (38 existing + 7 new QA tests in `test/google_login_multidevice_test.dart`) |
| `flutter build apk --debug` | `0` | `Built build\app\outputs\flutter-apk\app-debug.apk` (5.4s) |

## 3. Findings (New vs Pre-existing)

### New Findings (Non-Blocking)
- `[MINOR]` (`Owner: Bing`) — `lib/data/remote/sync_engine.dart:308,311` — `replaceAll('\\\\', '/')` matches two literal backslashes instead of one (`'\\'` or `r'\'`). No impact on Android/iOS and Windows is offline-only this phase; fix before enabling Windows sync.
- `[MINOR]` (`Owner: Bing`) — `lib/data/remote/supabase_service.dart:79-83` — Legacy compatibility stubs `signIn()` / `signUp()` are now unused after `ProfileScreen` migrated to `accountProvider`; safe to remove.
- `[MINOR]` (`Owner: Bing`) — `lib/data/remote/supabase_service.dart:49-54` — `_googleInitialization ??= google.initialize(...)` caches a failed `Future` if initialization fails transiently; reset on error to allow clean retry.

### Pre-existing / Outside-Scope Adjudications
- `lib/features/venues/venue_edit_screen.dart:158,234` — Confirmed pre-existing (`git diff HEAD` empty).
- 18 unformatted files in `lib/` & `test/` — Confirmed pre-existing, zero overlap with changed files.
- `lib/features/match_detail/match_recap_export_screen.dart` — Uncommitted edit dated `2026-12-20` (prior to this ticket); exclude from this feature's commit.

## 4. Untested Items & Residual Risks

1. **Physical Device Google Sign-In (Android & iOS):** OAuth client IDs, Android signing certificate SHA-1/SHA-256 fingerprint registration, and `google_sign_in ^7.2.0` native flow have not been executed on physical devices.
2. **iOS URL Scheme Callback:** `GOOGLE_IOS_CLIENT_ID` and `GOOGLE_REVERSED_CLIENT_ID` Xcode build settings and callback return path are verified statically in `Info.plist` only.
3. **Live Supabase Migration Application:** `0003_google_multidevice.sql` was audited statically against `0001_init.sql` and `0002_match_attack_direction.sql`, not yet applied to a live Supabase project (verify `matches_owned_venue_fk`, RLS policies, trigger behavior, and `fit-files` bucket policy on staging before production).
4. **Two-Device Sync & Conflict E2E:** Real cross-device LWW tie-break, lazy Storage `.fit.gz`/`.gpx.gz` download + KDE rebuild, and tombstone sync require live Supabase + 2 devices.
