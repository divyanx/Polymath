# Polymath Single-App Optimization & Performance Specification

Keeping `Do`, `Plan`, `Fit`, and `Zen` inside one app gives users one calm home. Without strict engineering rules, "all-in-one" apps quickly become slow, bloated, and battery-hungry. This document locks the budgets, module split, store delivery rules, and database layout that keep Polymath feeling as light as a paper note.

---

## 1. Hard Performance Budgets (CI Release Gates)

Every release build must stay inside these limits before shipping to users:

| Metric | Target Limit | Why It Matters |
| :--- | :--- | :--- |
| **Base store install (`iOS .ipa` / `Android .aab`)** | `< 35 MB` | Fast download even on mobile data. |
| **Cold launch to interactive `Do`** | `< 250 ms` (mid-range), `< 400 ms` (budget Android) | Opens faster than pulling out a paper list. |
| **Tap-to-check latency (`Do` task / `Fit` set)** | `< 16 ms` (1 frame) | Writes straight to local SQLite WAL; feels instant. |
| **Idle RAM (`Do` / `Plan`)** | `< 90 MB` | Zero ML models, video decoders, or 3D engines loaded. |
| **Peak active gym RAM (`Fit` + Voice + Posture AI)** | `< 280 MB` | Safe even on 4 GB RAM Android phones. |
| **Battery drain** | `< 1% / day` idle; `< 5% / hour` active workout | Never heats up the phone in a gym pocket. |
| **Frame rate** | Locked `60 / 120 FPS` (`< 1%` dropped frames) | Keeps springs and breathing smooth. |

---

## 2. Modular Feature Architecture (Strict Isolation in One App)

Each pillar compiles as its own isolated module (Swift Package Manager on Apple, Gradle + Android Dynamic Feature Modules, and route-split bundles on Web):

- **`PolymathCore` (`< 12 MB`, loads at launch):** Design tokens, SQLite WAL + PowerSync, auth, micro-varied sound bank, and haptic engine.
- **`FeatureDo` (`< 3 MB`, loads at launch):** Habits, top 3 Focus tasks, Priority Score, folded low-priority row, and `What now?`.
- **`FeaturePlan` (lazy-loaded on tap):** Calendar timeline, yearly goals, EventKit / Google Calendar bridges.
- **`FeatureFit` (lazy-loaded on tap):** Workout logger, `< 150 KB` 2.5D Rive Digital Twin, Home/Gym/Travel swap, `Fuel` Adaptive Diet, and `Check-in` Ghost Overlay.
- **`FeatureFitAI` (Android Dynamic Feature Module / iOS lazy framework):** `Sherpa-ONNX` + `Kokoro-82M` voice buddy + `Vision 3D` / `MediaPipe` Posture Coach. Uses **`0 MB` in RAM** until a user turns on Voice Buddy or Camera Form Check.
- **`FeatureZen` (lazy-loaded on tap):** OS app-shield extensions, calm organic breathing shader, and NSDR player.

### Clean Communication Rule (No Spaghetti Imports)
Modules never import each other directly. They share state only through local SQLite tables:
- Finishing a `Fit` workout marks the `"Strength training"` habit complete in `Do`.
- Tapping `"Groceries to Do"` inside `Fuel` adds one clean checklist item to `Do`.
- Starting `Zen` reads the 1 active Focus title straight from `Do`.

---

## 3. Zero-Bloat Asset & AI Model Delivery (2026 Store Standards)

### Apple (iOS 26 / iPadOS / macOS)
Polymath uses **Apple Background Assets** (Apple-Hosted Asset Packs, up to 200 GB included in the Apple Developer membership). This replaces legacy On-Demand Resources (`ODR`), which Apple deprecated ahead of early 2027.

- **`Essential` (inside the `< 35 MB` base install):** App icons, 4 studio canopy renders, organic Zen pebble, `1.2 MB` sound bank, `< 150 KB` Rive Digital Twin, and the `< 3 MB` read-only reference database.
- **`Prefetch` (quiet Wi-Fi download right after install):** Top 50 starter workout micro-videos (`~12 MB`).
- **`On-Demand` (`ensureLocalAvailability(of:)`):** Full `Home`, `Gym`, or `Travel` video packs, `Kokoro-82M int8` voice model (`~28 MB`, only if Voice Buddy is enabled), and optional `.usdz` AR models.

### Android
Polymath pairs **Play Feature Delivery** (splits heavy `FeatureFitAI` code out of the base install) with **Play Asset Delivery (`PAD`)** (`Fast-follow` for the top 50 starter clips and `On-Demand` for extra workout packs and voice weights).

### Smart LRU Disk Cache
- Default cap: `150 MB` (user-adjustable in Settings).
- Videos unused for 60 days clear automatically.
- Exercises in the user's **current weekly plan** stay pinned for 100% offline gym playback.

---

## 4. Two-Database SQLite Strategy (Instant Offline + Fast Sync)

Standard SQLite locks readers during writes. Polymath opens SQLite in **WAL mode (Write-Ahead Logging)** with:
- `PRAGMA journal_mode = WAL;`
- `PRAGMA synchronous = NORMAL;`
- `PRAGMA busy_timeout = 5000;`
- Periodic checkpointing so the WAL file stays small.

Reads and UI taps never stall while background sync writes updates. We also split storage into two databases:

1. **`polymath_ref.sqlite` (read-only, `< 3 MB` compressed, `FTS5` search indexed):** Holds `free-exercise-db` (800+ exercises), `IFCT 2017` Indian foods, and core `USDA` whole foods. Typing `"paneer"` or `"squat"` returns results in under `5 ms` with zero network calls and zero sync traffic.
2. **`polymath_user.sqlite` (synced via PowerSync):** Holds only personal user state (tasks, habits, sets, food logs, trend weight). Syncs in priority buckets: `Today` first (`< 50 KB`), older history in the background. Raw progress photos and live camera frames never touch SQLite; photos stay in a local biometric vault with optional Wi-Fi-only encrypted backup.

---

## 5. Memory, Thermal & Battery Discipline

- **1 Active Video Decoder Max:** Only one workout loop plays at a time. Scrolling away or leaving `Fit` releases the decoder immediately.
- **Strict 30-Second ML Teardown:** `Kokoro-82M` and `Vision` / `MediaPipe` Posture CV unload `30 seconds` after a workout finishes, or immediately on an OS memory warning.
- **Adaptive Shaders & Animations:** Pause on app backgrounding. Drop to calm static renders during iOS Low Power Mode or Android Battery Saver. Respect OS Reduced Motion everywhere.
- **Coalesced Sensors & Polling:** HealthKit (`HKObserverQuery`) and Health Connect (`WorkManager`) batch reads on foreground open plus every 6 hours. Only active Watch workouts stream live heart rate. Android `UsageStatsManager` runs only during an active Zen session and pauses when the screen turns off (`ACTION_SCREEN_OFF`).
- **Zero Idle Footprint for Unused Features:** Disabled pillars (`Fuel`, `Care`, `Zen`) register zero background tasks and zero open sockets.

---

## 6. Simplicity Guardrails (No Super-App Clutter)

- **Clean First Launch:** Opens straight into paper-clean `Polymath Do`. No forced 20-step fitness or diet onboarding. Users turn on `Plan`, `Fit`, `Fuel`, `Care`, or `Zen` naturally when they tap them.
- **Hide Unused Modules Toggle:** Settings includes one switch per optional pillar (`Fuel`, `Care`, `Zen`) so minimalists can keep the app razor-simple.
- **Navigation Depth Cap:** Max 3 bottom tabs (`Do | Plan | Fit`) plus the quick `Zen` pill on `Do`, max 1 sub-tab row inside `Fit` (`Train | Fuel | Check-in`), and zero nested side drawers.
