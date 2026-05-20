# Supabase RLS Fix, Storage, and RPC Setup — `profiles` & `salah_logs` Tables

This document contains the complete database migration steps to resolve RLS recursion errors, establish the `avatars` storage bucket with correct permissions, and define the necessary RPC procedures for pairing code expiration and unpairing.

---

## Complete Database Setup & Migration Script

Go to your **Supabase Dashboard → Table Editor → profiles → RLS Policies** and **delete all existing policies**, then run the complete script below in the **SQL Editor** to ensure everything is initialized properly:

```sql
-- ─── 1. EXTEND profiles TABLE ───────────────────────────────────────────
alter table profiles add column if not exists avatar_url text;
alter table profiles add column if not exists pair_code_expires_at timestamp with time zone;

-- ─── 2. DROP OLD POLICIES (Clean State) ──────────────────────────────────
drop policy if exists "Users can view pair" on profiles;
drop policy if exists "Users can read profiles" on profiles;
drop policy if exists "Enable read for all users" on profiles;
drop policy if exists "profiles_select" on profiles;
drop policy if exists "profiles_insert" on profiles;
drop policy if exists "profiles_update" on profiles;

drop policy if exists "Users read own logs" on salah_logs;
drop policy if exists "Partners read partner logs" on salah_logs;
drop policy if exists "Users insert own logs" on salah_logs;
drop policy if exists "Partners verify logs" on salah_logs;
drop policy if exists "logs_select" on salah_logs;
drop policy if exists "logs_insert" on salah_logs;
drop policy if exists "logs_update" on salah_logs;
drop policy if exists "logs_delete" on salah_logs;

-- ─── 3. NON-RECURSIVE HELPER FUNCTION ───────────────────────────────────
-- This runs as the DB superuser (SECURITY DEFINER) so it bypasses RLS,
-- breaking any recursive loops when checking profile pairing relationships.
create or replace function get_my_pair_id()
returns text
language sql
security definer
stable
as $$
  select pair_id from profiles where id = auth.uid();
$$;

-- ─── 4. PROFILES RLS POLICIES ───────────────────────────────────────────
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

-- ─── 5. SALAH LOGS RLS POLICIES ─────────────────────────────────────────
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

-- Users can delete their own logs (unlog)
create policy "logs_delete"
  on salah_logs for delete
  using (user_id = auth.uid());

-- ─── 6. STORAGE BUCKET FOR AVATARS ──────────────────────────────────────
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

-- ─── 7. SECURE RPC PROCEDURES ───────────────────────────────────────────

-- Secure UNPAIR RPC function (runs as SECURITY DEFINER to bypass RLS restrictions)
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
  
  -- If paired, set pair_id to null for both users
  if my_pair_id is not null then
    update profiles set pair_id = null where pair_id = my_pair_id;
  end if;
end;
$$;

-- Secure JOIN PAIR RPC function (runs as SECURITY DEFINER to enforce 15-minute expiration)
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
```

---

## Steps to Execute

1. Open your [Supabase Dashboard](https://supabase.com/dashboard).
2. Go to your project and open the **SQL Editor**.
3. Create a **New Query**, paste the entire block above, and click **Run** (or `Cmd + Enter`).
4. Ensure **RLS is enabled** on both `profiles` and `salah_logs` tables.
5. In your application, restart the development server or refresh the state — everything will connect flawlessly! ✅
