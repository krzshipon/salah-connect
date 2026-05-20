-- ============================================================
-- SalahConnect — Supabase Database Schema
-- Run in: Supabase Dashboard → SQL Editor
-- ============================================================

-- TABLE 1: profiles
create table if not exists profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  email text,
  display_name text default '',
  pair_id text
);

alter table profiles enable row level security;

-- Users can read/write only their own profile
create policy "Users manage own profile"
  on profiles for all
  using (auth.uid() = id)
  with check (auth.uid() = id);

-- Users can read their partner's profile (for display name etc.)
create policy "Partners can read each other"
  on profiles for select
  using (
    pair_id is not null and
    pair_id in (
      select pair_id from profiles where id = auth.uid()
    )
  );

-- ============================================================

-- TABLE 2: salah_logs
create table if not exists salah_logs (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references profiles(id) on delete cascade,
  waqt_name text not null check (waqt_name in ('fajr','dhuhr','asr','maghrib','isha')),
  log_date date not null,
  status text not null default 'pending' check (status in ('pending','verified')),
  unique (user_id, waqt_name, log_date)
);

alter table salah_logs enable row level security;

-- Users can read own logs
create policy "Users read own logs"
  on salah_logs for select
  using (auth.uid() = user_id);

-- Partners can read each other's logs (for dashboard)
create policy "Partners read partner logs"
  on salah_logs for select
  using (
    exists (
      select 1 from profiles p1
      join profiles p2 on p1.pair_id = p2.pair_id
      where p1.id = auth.uid()
        and p2.id = salah_logs.user_id
        and p1.pair_id is not null
    )
  );

-- Users can insert their own logs
create policy "Users insert own logs"
  on salah_logs for insert
  with check (auth.uid() = user_id);

-- Partners can update (verify) the log
create policy "Partners verify logs"
  on salah_logs for update
  using (
    exists (
      select 1 from profiles p1
      join profiles p2 on p1.pair_id = p2.pair_id
      where p1.id = auth.uid()
        and p2.id = salah_logs.user_id
        and p1.pair_id is not null
    )
  );
