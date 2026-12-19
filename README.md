# Havfc

Offline-first football performance analytics for Garmin Forerunner 55 (`.FIT` primary, `.GPX` fallback). Built with Flutter, Riverpod, Drift (SQLite), and optional Supabase sync.

See `docs/havfc_product_technical_design_spec.md` for the full product and technical specification.

## Features (v1.0 MVP)

- Import `.FIT` / `.GPX` via file picker; parsing and signal processing run in a background isolate.
- Signal cleaning: GPS outlier rejection (> 11.5 m/s or > 15 m jump), EMA smoothing, interpolated gaps.
- Metrics: total distance, top speed, sprint count and distance, speed zones, heart-rate zones, work rate (m/min), first-half vs second-half comparison, stamina drops.
- Venue library with multi-format dimensions (11v11, Mini Soccer 7v7/8v8, Futsal outdoor) and 4-corner GPS calibration; auto-detection within 150 m.
- 2D pitch projection (homography), KDE heatmap, and 2D replay with 1x/2x/5x/10x playback.
- Match log: metadata (position, score, goals, assists, personal rating, notes), manual half-time split slider, and cross-match trend chart.
- Optional multi-device sync (Supabase Auth, PostgreSQL, Storage) with offline-first queue.

## Development

```bash
flutter pub get
dart run build_runner build
flutter run
```

Run tests and analyzer:

```bash
flutter analyze
flutter test
```

Build Android debug APK:

```bash
flutter build apk --debug
```

## Supabase Sync (Optional)

Create a Supabase project, then apply `supabase/migrations/0001_init.sql` in the SQL Editor. It creates the `venues` and `matches` tables with Row Level Security, the private `fit-files` storage bucket, and owner-only storage policies.

Run the app with credentials:

```bash
flutter run \
  --dart-define=SUPABASE_URL=https://YOUR-PROJECT.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=YOUR-ANON-KEY
```

Without these defines, Havfc runs fully offline and the Sync section stays disabled. For Android releases, pass the same `--dart-define` flags to `flutter build apk --release`.

## Project Layout

- `lib/core/` — palette, defaults, theme/widgets, math and formatting utilities.
- `lib/domain/` — models, signal processor, analytics engine, pitch calibrator.
- `lib/data/` — FIT/GPX parsers, Drift database, compressed raw/track store, repository, Supabase sync.
- `lib/features/` — shell, home, matches, match detail (overview/heatmap/replay), import, venues, profile.
- `supabase/migrations/` — PostgreSQL + Storage schema.
- `.github/workflows/ci.yml` — analyze, test, Android and iOS (no codesign) builds.

## v2.0 (Out of Scope)

- Shareable match card export (PNG / Instagram Story).
- Strava / Garmin Connect auto-sync OAuth.
- Multi-player mode and teammate comparison.
- Inbound OS share-sheet file handoff.
