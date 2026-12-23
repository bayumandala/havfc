-- Sync external source ID (e.g. garmin:<activityId>) across devices.
alter table public.matches add column if not exists external_id text;

create index if not exists matches_user_external_id_idx
  on public.matches (user_id, external_id)
  where external_id is not null;
