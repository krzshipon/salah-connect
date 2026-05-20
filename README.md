# 🕋 SalahConnect

[![Flutter](https://img.shields.io/badge/Flutter-3.41%2B-02569B?logo=flutter&logoColor=white&style=flat-square)](https://flutter.dev)
[![Supabase](https://img.shields.io/badge/Supabase-Backend-3ECF8E?logo=supabase&logoColor=white&style=flat-square)](https://supabase.com)
[![Architecture](https://img.shields.io/badge/Pattern-Clean%20Architecture-1E8CFF?style=flat-square)](#-architecture-blueprint)
[![License](https://img.shields.io/badge/License-MIT-4CAF50?style=flat-square)](LICENSE)

A beautiful, dark-themed daily Salah tracking and mutual verification application. Designed exclusively for pairs—spouses, close friends, or accountability partners—to encourage and verify each other's prayers in real time.

---

## 💡 The Core Concept

SalahConnect is built around **mutual accountability**. You cannot verify your own prayers; you log them, and your partner confirms them.

<p align="center">
  <img src="assets/images/core_concept.png" width="600" alt="SalahConnect Core Concept Flow" />
</p>

### 🔄 The Verification Loop

```mermaid
flowchart LR
    A[You Pray] -->|Tap Waqt| B(Status: Pending)
    B -->|Syncs Instantly| C[Partner Sees logs]
    C -->|Taps to Confirm| D(Status: Verified)
    D -->|Updates Streaks| E[Weekly & Monthly Reports]
    
    style B fill:#FFB300,stroke:#333,stroke-width:2px,color:#000
    style D fill:#4CAF50,stroke:#333,stroke-width:2px,color:#fff
    style E fill:#1E8CFF,stroke:#333,stroke-width:2px,color:#fff
```

---

## ✨ Core Features

### ⚡ Real-Time Dual Column Grid
View today's 5 Waqts (Fajr, Dhuhr, Asr, Maghrib, Isha) side-by-side. 
* **Zero Polling:** Uses Supabase WebSockets (`.stream()`) to sync states instantly between devices.
* **Snappy Performance:** Incorporates optimistic state transitions to ensure taps respond instantaneously, with background correction.

### 🤝 Secure Pairing Mechanics
* Generates a 6-character invite code.
* Shares securely and processes pairing using database RPC functions to establish a unified pairing session.

### 📊 Client-Side Analytics
* **Weekly Bar Chart:** Track verified prayers completed over the past 7 days side-by-side with your partner.
* **Monthly Calendar:** Highlights streaks in green when both partners complete all 5 daily prayers in sync.

---

## 🎨 Visual System & Theme

SalahConnect follows a clean, dark corporate aesthetic configured to minimize eye strain during late-night and early-morning hours.

| State | Visual Indicator | HEX Color | Purpose |
| :--- | :---: | :---: | :--- |
| **Unlogged** | Hollow / Slate Border | `#162032` | Prayer has not been logged yet |
| **Pending** | Solid Gold / Amber | `#FFB300` | Logged by user, waiting for partner verification |
| **Verified (Me)** | Electric Blue Accent | `#1E8CFF` | Verified prayer belonging to you |
| **Verified (Partner)** | Coral Pink Accent | `#FF6B6B` | Verified prayer belonging to your partner |
| **In Sync (Both)** | Solid Emerald Green | `#4CAF50` | Calendar state indicating both partners completed all 5 prayers |

---

## 🚀 Quick Start Guide

### 1. Prerequisites
* **Flutter SDK:** version `3.41+`
* **Supabase Account:** Free tier is sufficient

### 2. Backend Setup
1. Create a new project in the [Supabase Dashboard](https://supabase.com).
2. Navigate to the **SQL Editor** and run the schema script located in [supabase_schema.sql](file:///Users/shipon/Projects/Personal/SalahConnect/docs/supabase_schema.sql).
3. If you encounter RLS recursion errors, apply the quick-fix script in [RLS_FIX.md](file:///Users/shipon/Projects/Personal/SalahConnect/docs/RLS_FIX.md).
4. Go to **Authentication → Providers** and enable **Google Sign-In**.

### 3. Client Configuration
Create and edit your Supabase keys inside [supabase_constants.dart](file:///Users/shipon/Projects/Personal/SalahConnect/lib/core/constants/supabase_constants.dart):

```dart
class SupabaseConstants {
  static const String supabaseUrl = 'https://your-project-id.supabase.co';
  static const String supabaseAnonKey = 'your-anon-api-key';
}
```

### 4. Running the App
Open your terminal inside the project root and run:

```bash
# Get dependencies
flutter pub get

# Launch on a connected device/emulator
flutter run
```

---

## 📐 Architecture Blueprint

The codebase is built on **Clean Architecture** patterns segmented by features, allowing clear delegation of data, domain rules, and UI:

```
lib/
├── core/
│   ├── constants/       # Core theme values, styles, and API credentials
│   ├── errors/          # Common exception handlers
│   └── router/          # GoRouter auth guards and Tab layout shell
└── features/
    ├── auth/            # Sign-in/up logic and local profile caching
    ├── pairing/         # 6-character link invitation system
    ├── dashboard/       # Core live dual-columns & Waqt cards
    └── reports/         # Weekly statistics & Monthly calendar widgets
```

> [!NOTE]
> **Developer Documentation:** If you are an AI agent or a developer looking to extend the codebase, please read the detailed **[AI Knowledge Base & Developer Resource](file:///Users/shipon/Projects/Personal/SalahConnect/docs/ai_knowledge_base.md)** inside the `docs/` folder to understand database RLS structures, pairing RPC transactions, and optimistic provider lifecycles.

---

## 📄 License
This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.
