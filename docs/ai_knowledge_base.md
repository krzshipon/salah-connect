# SalahConnect — AI Knowledge Base & Technical Guide

Welcome, AI Assistant! This document is designed to provide you with an immediate, deep understanding of the **SalahConnect** codebase, its architecture, data models, state flows, and custom database solutions. 

Reading this document will save you from scanning the entire project. It contains all the necessary context to help you write bugs-free, idiomatically consistent code in this repository.

---

## 1. Project Concept & Business Rules

**SalahConnect** is a daily Salah tracking and verification mobile application designed for exactly **two paired users** (e.g., spouses, close friends, or accountability partners). 

### Key Business Rules:
1. **The Consent-Based Verification Loop**: 
   * A user **cannot self-verify** their prayers.
   * Tapping a prayer logs it as `pending`.
   * Only the user's **partner** can tap that prayer card to mark it as `verified`.
2. **Zero-Polling Real-time Sync**:
   * The app does not use background polling or push notifications.
   * It relies entirely on **Supabase Realtime Streams (`.stream()`)** over WebSockets.
   * When both users have the app open, changes made by one user reflect instantly on the other's dashboard.
3. **Analytics**:
   * **Weekly**: Side-by-side bar chart showing verified prayer counts for each user over the past 7 days, streaks, and accountability insights.
   * **Monthly**: A calendar grid highlighting days when either partner, or both partners, completed all 5 prayers (`verified`).

---

## 2. Technical Stack

* **Frontend Framework**: Flutter (Dart)
* **Backend as a Service (BaaS)**: Supabase (Auth, Postgres DB, Realtime, RPC)
* **Routing**: GoRouter (with reactive redirects)
* **State Management**: Provider (ChangeNotifier)
* **Charts**: `fl_chart`
* **Local Storage**: Shared Preferences (for caching the local profile picture path)

---

## 3. Architecture Overview

The codebase is strictly organized using **Clean Architecture** principles structured by **feature**:

```
lib/
├── core/
│   ├── constants/       # Global constants (colors, text styles, Supabase credentials)
│   │   ├── app_colors.dart
│   │   ├── app_text_styles.dart
│   │   └── supabase_constants.dart
│   ├── errors/          # Base failure classes
│   └── router/          # App router configuration (GoRouter)
│       └── app_router.dart
└── features/
    ├── auth/            # Authentication & Onboarding (Google OAuth, profile setup)
    ├── pairing/         # 6-character code matching system
    ├── dashboard/       # Core screen showing today's Waqts and status grid
    └── reports/         # Analytics (Weekly bar charts & Monthly calendars)
```

Each feature is divided into three layers:
1. **Domain**: Contains entities, repository interfaces, and use cases.
2. **Data**: Contains models, data sources (remote/local), and repository implementations.
3. **Presentation**: Contains UI pages, widgets, and State Providers.

Dependencies are manually wired up in [main.dart](file:///Users/shipon/Projects/Personal/SalahConnect/lib/main.dart) using a `MultiProvider` at the root of the app.

---

## 4. Database Schema & RLS Solutions

The database schema is defined in [supabase_schema.sql](file:///Users/shipon/Projects/Personal/SalahConnect/docs/supabase_schema.sql).

### Table 1: `profiles`
Represents the user's account details.
* `id` (`uuid`, primary key, references `auth.users(id)`)
* `email` (`text`)
* `display_name` (`text`, default `''`)
* `pair_id` (`text`, nullable)
  * **Gotcha**: Until a user is paired, `pair_id` holds their generated 6-character alphanumeric invite code (length $\le 8$).
  * Once paired, `pair_id` is replaced on *both* users' profiles with a shared UUID (length $> 8$).

### Table 2: `salah_logs`
Represents logged prayers.
* `id` (`uuid`, primary key, default `gen_random_uuid()`)
* `user_id` (`uuid`, references `profiles(id)`)
* `waqt_name` (`text`, check constraint: `'fajr'`, `'dhuhr'`, `'asr'`, `'maghrib'`, `'isha'`)
* `log_date` (`date`)
* `status` (`text`, check constraint: `'pending'`, `'verified'`)
* Unique constraint: `(user_id, waqt_name, log_date)` prevents duplicate logs per day.

---

### Row Level Security (RLS) & The Infinite Recursion Fix
Because partners need to view and update each other's logs, normal RLS queries checking the `profiles` table to see if users share a `pair_id` would result in **infinite recursion** (Postgres error `42P17`).

To solve this, a `SECURITY DEFINER` helper function is declared in [RLS_FIX.md](file:///Users/shipon/Projects/Personal/SalahConnect/docs/RLS_FIX.md). It executes as the database superuser, bypassing RLS checks to retrieve the user's `pair_id` in a single step:

```sql
CREATE OR REPLACE FUNCTION get_my_pair_id()
RETURNS text
LANGUAGE sql
SECURITY DEFINER
STABLE
AS $$
  SELECT pair_id FROM profiles WHERE id = auth.uid();
$$;
```

#### RLS Policies Implemented:
* **`profiles` (SELECT)**:
  ```sql
  id = auth.uid() OR (pair_id IS NOT NULL AND pair_id = get_my_pair_id())
  ```
* **`profiles` (INSERT/UPDATE)**: Only allowed for `id = auth.uid()`.
* **`salah_logs` (SELECT)**:
  ```sql
  user_id = auth.uid() OR user_id IN (
    SELECT id FROM profiles WHERE pair_id = get_my_pair_id() AND pair_id IS NOT NULL
  )
  ```
* **`salah_logs` (UPDATE/Verification)**: Allowed if the log belongs to the user or to their partner (same `pair_id`).

---

## 5. State Management & Navigation Flow

### A. Routing and Authentication Redirects
[app_router.dart](file:///Users/shipon/Projects/Personal/SalahConnect/lib/core/router/app_router.dart) listens directly to `AuthProvider`. It applies sequential redirection rules based on the user's onboarding state:
1. **Initial/Loading**: No redirect.
2. **Unauthenticated**: Redirects to `/login`.
3. **No Display Name**: If the user is authenticated but `displayName` is empty, redirects to `/setup` (`profile_setup_page.dart`).
4. **Unpaired**: If the user has a display name but `isPaired` is false, redirects to `/pair` (`pairing_page.dart`).
5. **Ready**: If fully setup and paired, redirects to `/home` (the main tabbed interface).

*Note: The `/home` shell uses an `IndexedStack` to preserve the state and active WebSocket stream of `DashboardPage` when switching to the Reports tab.*

### B. Optimistic UI Updates in the Dashboard
To achieve a "snappy" user experience, [dashboard_provider.dart](file:///Users/shipon/Projects/Personal/SalahConnect/lib/features/dashboard/presentation/providers/dashboard_provider.dart) implements **optimistic updates** for its three core operations:

1. **`logWaqt`**:
   * Adds a temporary `SalahLog` with `status = pending` and a temporary ID (`temp_...`) to local state immediately.
   * Calls the remote use case.
   * If remote execution fails, rolls back the change and sets `errorMessage`.
   * If successful, the remote Realtime stream automatically updates the local log with the true database row.
2. **`verifyWaqt`**:
   * Instantly changes the status of the target log in the local list to `verified`.
   * Calls the remote database verification.
   * Restores snapshot on failure.
3. **`deleteWaqt`**:
   * Instatically removes the log from the local list.
   * Triggers remote database deletion.
   * Restores snapshot on failure.

---

## 6. Pairing System Implementation

The pairing logic is controlled by [pairing_data_source.dart](file:///Users/shipon/Projects/Personal/SalahConnect/lib/features/pairing/data/datasources/pairing_data_source.dart):
* **Generating a Code**: A random 6-character alphanumeric string is generated and saved as the current user's `pair_id`.
* **Joining a Partner**: Since updating another user's profile row is blocked by RLS, joining relies on a database RPC function `join_pair` which takes the 6-character invite code, generates a new shared UUID, and updates *both* profiles inside a single transaction.

---

## 7. Key Files to Refer To
If you need to edit or extend a feature, start with these key files:
* **Entrypoint & DI**: [main.dart](file:///Users/shipon/Projects/Personal/SalahConnect/lib/main.dart)
* **Design Guidelines**: [spec.txt](file:///Users/shipon/Projects/Personal/SalahConnect/docs/spec.txt)
* **Auth State & Refresh**: [auth_provider.dart](file:///Users/shipon/Projects/Personal/SalahConnect/lib/features/auth/presentation/providers/auth_provider.dart)
* **Real-time Logic**: [dashboard_provider.dart](file:///Users/shipon/Projects/Personal/SalahConnect/lib/features/dashboard/presentation/providers/dashboard_provider.dart)
* **Reports Logic**: [report_usecases.dart](file:///Users/shipon/Projects/Personal/SalahConnect/lib/features/reports/domain/usecases/report_usecases.dart)
* **SQL Setup**: [supabase_schema.sql](file:///Users/shipon/Projects/Personal/SalahConnect/docs/supabase_schema.sql) and [RLS_FIX.md](file:///Users/shipon/Projects/Personal/SalahConnect/docs/RLS_FIX.md)
