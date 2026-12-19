-- Havfc — Supabase PostgreSQL + Storage schema (spec section 4)
-- Apply in: Supabase Dashboard -> SQL Editor, or `supabase db push`.

create table if not exists public.venues (
  id uuid primary key,
  user_id uuid not null references auth.users (id) on delete cascade,
  name text not null,
  format text not null,
  length_m double precision not null,
  width_m double precision not null,
  corners_json text not null,
  center_lat double precision not null,
  center_lon double precision not null,
  updated_at timestamptz not null default now(),
  deleted_at timestamptz
);

create table if not exists public.matches (
  id uuid primary key,
  user_id uuid not null references auth.users (id) on delete cascade,
  venue_id uuid references public.venues (id),
  played_at timestamptz not null,
  title text not null,
  position text not null default '',
  score_for integer not null default 0,
  score_against integer not null default 0,
  goals integer not null default 0,
  assists integer not null default 0,
  rating double precision,
  notes text not null default '',
  duration_sec integer not null default 0,
  half_split_json text,
  total_distance_m double precision not null default 0,
  top_speed_kmh double precision not null default 0,
  sprint_count integer not null default 0,
  avg_hr integer,
  max_hr integer,
  work_rate_mpm double precision not null default 0,
  metrics_json text not null default '{}',
  raw_file_path text,
  sync_status text not null default 'synced',
  updated_at timestamptz not null default now(),
  deleted_at timestamptz
);

create index if not exists matches_user_updated_idx on public.matches (user_id, updated_at);
create index if not exists venues_user_updated_idx on public.venues (user_id, updated_at);

-- Row Level Security: each user sees and writes only their own rows.
alter table public.venues enable row level security;
alter table public.matches enable row level security;

drop policy if exists "venues_owner" on public.venues;
create policy "venues_owner" on public.venues
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

drop policy if exists "matches_owner" on public.matches;
create policy "matches_owner" on public.matches
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

-- Private storage bucket for raw .FIT/.GPX.gz files.
-- Objects are stored under: <user_id>/matches/<match_id>/<file>.gz
insert into storage.buckets (id, name, public)
values ('fit-files', 'fit-files', false)
on conflict (id) do nothing;

drop policy if exists "fit_files_owner" on storage.objects;
create policy "fit_files_owner" on storage.objects
  for all to authenticated
  using (
    bucket_id = 'fit-files'
    and (storage.foldername(name))[1] = auth.uid()::text
  )
  with check (
    bucket_id = 'fit-files'
    and (storage.foldername(name))[1] = auth.uid()::text
  );
