alter table public.matches
  add column if not exists attack_direction text not null default 'right';
