-- ============================================================
-- SalahConnect — Supabase Database Schema
-- Run in: Supabase Dashboard → SQL Editor
-- ============================================================

-- TABLE 1: profiles
create table if not exists profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  email text,
  display_name text default '',
  pair_id text,
  avatar_url text,
  pair_code_expires_at timestamp with time zone
);

alter table profiles enable row level security;

-- Drop old broken policies if any
drop policy if exists "Users manage own profile" on profiles;
drop policy if exists "Partners can read each other" on profiles;
drop policy if exists "profiles_select" on profiles;
drop policy if exists "profiles_insert" on profiles;
drop policy if exists "profiles_update" on profiles;

-- ─── Create a non-recursive helper function ──────────────────────────────
-- This runs as the DB superuser (SECURITY DEFINER) so it bypasses RLS,
-- breaking the recursion when fetching partner profile rows.
create or replace function get_my_pair_id()
returns text
language sql
security definer
stable
as $$
  select pair_id from profiles where id = auth.uid();
$$;

-- ─── profiles RLS Policies ────────────────────────────────────────────────
-- Users can read their own profile OR any profile with the same pair_id
create policy "profiles_select"
  on profiles for select
  using (
    id = auth.uid()
    or (pair_id is not null and pair_id = get_my_pair_id())
  );

-- Users can only insert their own profile row
create policy "profiles_insert"
  on profiles for insert
  with check (id = auth.uid());

-- Users can only update their own profile row
create policy "profiles_update"
  on profiles for update
  using (id = auth.uid())
  with check (id = auth.uid());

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

-- Drop old policies
drop policy if exists "Users read own logs" on salah_logs;
drop policy if exists "Partners read partner logs" on salah_logs;
drop policy if exists "Users insert own logs" on salah_logs;
drop policy if exists "Partners verify logs" on salah_logs;
drop policy if exists "logs_select" on salah_logs;
drop policy if exists "logs_insert" on salah_logs;
drop policy if exists "logs_update" on salah_logs;

-- ─── salah_logs RLS Policies ──────────────────────────────────────────────
-- Users can read logs belonging to anyone in their pair
create policy "logs_select"
  on salah_logs for select
  using (
    user_id = auth.uid()
    or user_id in (
      select id from profiles
      where pair_id = get_my_pair_id()
        and pair_id is not null
    )
  );

-- Users can insert their own logs
create policy "logs_insert"
  on salah_logs for insert
  with check (user_id = auth.uid());

-- Users can update (verify) their partner's logs (or their own)
create policy "logs_update"
  on salah_logs for update
  using (
    user_id = auth.uid()
    or user_id in (
      select id from profiles
      where pair_id = get_my_pair_id()
        and pair_id is not null
    )
  );

-- Users can delete their own logs
create policy "logs_delete"
  on salah_logs for delete
  using (user_id = auth.uid());

-- ============================================================

-- TABLE 3: storage.objects (for Avatars)
-- Create the storage bucket for avatars if not exists
insert into storage.buckets (id, name, public)
values ('avatars', 'avatars', true)
on conflict (id) do nothing;

-- Set up Storage RLS Policies for avatars bucket
drop policy if exists "Allow public read access to avatars" on storage.objects;
drop policy if exists "Allow authenticated users to upload avatar" on storage.objects;
drop policy if exists "Allow authenticated users to update avatar" on storage.objects;
drop policy if exists "Allow authenticated users to delete avatar" on storage.objects;

create policy "Allow public read access to avatars"
  on storage.objects for select
  using (bucket_id = 'avatars');

create policy "Allow authenticated users to upload avatar"
  on storage.objects for insert
  with check (
    bucket_id = 'avatars' 
    and auth.role() = 'authenticated' 
    and (storage.foldername(name))[1] = auth.uid()::text
  );

create policy "Allow authenticated users to update avatar"
  on storage.objects for update
  using (
    bucket_id = 'avatars' 
    and auth.role() = 'authenticated' 
    and (storage.foldername(name))[1] = auth.uid()::text
  );

create policy "Allow authenticated users to delete avatar"
  on storage.objects for delete
  using (
    bucket_id = 'avatars' 
    and auth.role() = 'authenticated' 
    and (storage.foldername(name))[1] = auth.uid()::text
  );

-- ============================================================

-- RPC FUNCTIONS

-- 1. Secure UNPAIR RPC function (runs as SECURITY DEFINER to bypass RLS limits)
create or replace function unpair_users()
returns void
language plpgsql
security definer
as $$
declare
  my_pair_id text;
begin
  -- Get the current user's pair_id
  select pair_id into my_pair_id from profiles where id = auth.uid();
  
  -- If paired, set pair_id to null and avatar_url to null (optional) for both users
  if my_pair_id is not null then
    update profiles set pair_id = null where pair_id = my_pair_id;
  end if;
end;
$$;

-- 2. Secure JOIN PAIR RPC function to enforce 15-minute expiration
create or replace function join_pair(pair_code text)
returns void
language plpgsql
security definer
as $$
declare
  partner_id uuid;
  new_pair_id uuid;
begin
  -- Find the partner who generated this code and verify it is not expired
  select id into partner_id 
  from profiles 
  where pair_id = pair_code 
    and pair_code_expires_at > now();
    
  if partner_id is null then
    raise exception 'Invalid or expired pair code';
  end if;
  
  -- Generate a fresh shared UUID for the pairing session
  new_pair_id := gen_random_uuid();
  
  -- Update both profile rows
  update profiles 
  set pair_id = new_pair_id::text, pair_code_expires_at = null 
  where id = auth.uid() or id = partner_id;
end;
$$;
