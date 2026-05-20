# Supabase RLS Fix — `profiles` Table

## The Problem

You have an **infinite recursion** error (`code: 42P17`) on the `profiles` table.

This happens when an RLS policy on `profiles` tries to **read from `profiles` itself**  
to check permissions — causing an infinite loop.

For example, a policy like this causes the issue:
```sql
-- ❌ BROKEN — reads profiles to check profiles → infinite recursion
CREATE POLICY "Users can view pair" ON profiles
  USING (
    pair_id = (SELECT pair_id FROM profiles WHERE id = auth.uid())
  );
```

---

## The Fix

Go to your **Supabase Dashboard → Table Editor → profiles → RLS Policies**  
and **delete all existing policies**, then run this SQL in the **SQL Editor**:

```sql
-- ─── DROP old broken policies ───────────────────────────────────────────
DROP POLICY IF EXISTS "Users can view pair" ON profiles;
DROP POLICY IF EXISTS "Users can read profiles" ON profiles;
DROP POLICY IF EXISTS "Enable read for all users" ON profiles;
-- (drop any other policies you created on profiles)

-- ─── Create a non-recursive helper function ──────────────────────────────
-- This runs as the DB superuser (SECURITY DEFINER) so it bypasses RLS,
-- breaking the recursion.
CREATE OR REPLACE FUNCTION get_my_pair_id()
RETURNS text
LANGUAGE sql
SECURITY DEFINER
STABLE
AS $$
  SELECT pair_id FROM profiles WHERE id = auth.uid();
$$;

-- ─── profiles: SELECT ────────────────────────────────────────────────────
-- Users can read their own profile OR any profile with the same pair_id
CREATE POLICY "profiles_select"
  ON profiles FOR SELECT
  USING (
    id = auth.uid()
    OR (pair_id IS NOT NULL AND pair_id = get_my_pair_id())
  );

-- ─── profiles: INSERT ────────────────────────────────────────────────────
-- Users can only insert their own profile row
CREATE POLICY "profiles_insert"
  ON profiles FOR INSERT
  WITH CHECK (id = auth.uid());

-- ─── profiles: UPDATE ────────────────────────────────────────────────────
-- Users can only update their own profile row
CREATE POLICY "profiles_update"
  ON profiles FOR UPDATE
  USING (id = auth.uid())
  WITH CHECK (id = auth.uid());

-- ─── salah_logs: SELECT ──────────────────────────────────────────────────
-- Users can read logs belonging to anyone in their pair
CREATE POLICY "logs_select"
  ON salah_logs FOR SELECT
  USING (
    user_id = auth.uid()
    OR user_id IN (
      SELECT id FROM profiles
      WHERE pair_id = get_my_pair_id()
        AND pair_id IS NOT NULL
    )
  );

-- ─── salah_logs: INSERT ──────────────────────────────────────────────────
CREATE POLICY "logs_insert"
  ON salah_logs FOR INSERT
  WITH CHECK (user_id = auth.uid());

-- ─── salah_logs: UPDATE ──────────────────────────────────────────────────
-- Users can verify their partner's logs (update status)
CREATE POLICY "logs_update"
  ON salah_logs FOR UPDATE
  USING (
    user_id = auth.uid()
    OR user_id IN (
      SELECT id FROM profiles
      WHERE pair_id = get_my_pair_id()
        AND pair_id IS NOT NULL
    )
  );
```

---

## Steps

1. Open [Supabase Dashboard](https://supabase.com/dashboard)
2. Go to your project → **SQL Editor**
3. Paste the entire SQL block above and click **Run**
4. Make sure **RLS is enabled** on both `profiles` and `salah_logs` tables  
   (Table Editor → click the table → toggle RLS on)
5. Restart the app — the error will be gone ✅

---

## Verify

After applying, run this in the SQL Editor to confirm no recursion:
```sql
SELECT * FROM profiles LIMIT 1;
```
If it returns without error, you're good.
