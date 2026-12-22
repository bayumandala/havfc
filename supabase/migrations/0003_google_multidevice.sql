-- updated_at is a server cursor. modified_at is the last client edit.
create table public.profiles (
  user_id uuid primary key references auth.users(id) on delete cascade,
  email text,
  display_name text,
  avatar_url text,
  modified_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
alter table public.profiles enable row level security;
create policy profiles_owner on public.profiles for all to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

alter table public.venues add column modified_at timestamptz;
alter table public.matches add column modified_at timestamptz;
update public.venues set modified_at = updated_at;
update public.matches set modified_at = updated_at;
alter table public.venues alter column modified_at set not null;
alter table public.matches alter column modified_at set not null;
alter table public.venues alter column modified_at set default now();
alter table public.matches alter column modified_at set default now();

alter table public.venues add constraint venues_user_id_id_unique unique (user_id, id);
alter table public.matches add constraint matches_owned_venue_fk
  foreign key (user_id, venue_id) references public.venues(user_id, id) not valid;

create function public.havfc_stamp_sync_write() returns trigger
language plpgsql set search_path = '' as $$
begin
  -- Hold writes in timestamp order across transactions for inclusive cursor reads.
  perform pg_catalog.pg_advisory_xact_lock(42781, tg_relid::integer);
  if tg_op = 'UPDATE' and new.modified_at <= old.modified_at then
    return null;
  end if;
  new.updated_at := pg_catalog.clock_timestamp();
  return new;
end;
$$;

create trigger profiles_sync_write before insert or update on public.profiles
  for each row execute function public.havfc_stamp_sync_write();
create trigger venues_sync_write before insert or update on public.venues
  for each row execute function public.havfc_stamp_sync_write();
create trigger matches_sync_write before insert or update on public.matches
  for each row execute function public.havfc_stamp_sync_write();

-- Cloud deletions propagate as tombstones.
revoke delete on public.profiles, public.venues, public.matches from anon, authenticated;

update storage.buckets set public = false where id = 'fit-files';
drop policy if exists fit_files_owner on storage.objects;
create policy fit_files_owner on storage.objects for all to authenticated
  using (bucket_id = 'fit-files' and (storage.foldername(name))[1] = (select auth.uid())::text)
  with check (
    bucket_id = 'fit-files'
    and (storage.foldername(name))[1] = (select auth.uid())::text
    and cardinality(storage.foldername(name)) = 3
    and (storage.foldername(name))[2] = 'matches'
    and (storage.foldername(name))[3] ~ '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
    and storage.filename(name) in (
      (storage.foldername(name))[3] || '.fit.gz',
      (storage.foldername(name))[3] || '.gpx.gz'
    )
  );
