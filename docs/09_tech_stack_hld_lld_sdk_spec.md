# Polymath Plan 8: Tech Stack, HLD, LLD & Native Apple / Android SDK Blueprint

This document locks the engineering foundation for Polymath before writing Stage 1 code inside `/Users/divyansh/Personal/polymath`:
- The exact tech stack across all 6 devices and cloud backend.
- The **High-Level Design (HLD)** showing how every piece talks to every other piece.
- The **Low-Level Design (LLD)** covering tables, sync buckets, module rules, and security.
- Every native **Apple SDK / API** (19 frameworks) and **Android SDK / API** (19 frameworks) we connect so the app feels handcrafted by the platform team.

All technical terms are explained once in plain English. Zero em dashes, zero en dashes.

---

## 1. Final Locked Tech Stack (Every Layer & Why)

| Layer | Locked Choice | Why We Chose It |
| :--- | :--- | :--- |
| **Apple App (iPhone, iPad, Mac, Watch)** | **Swift 6** (strict concurrency) + **SwiftUI** + Liquid Glass | Native 120 FPS ProMotion animations, smallest memory footprint, instant access to `FoundationModels`, `AlarmKit`, `HealthKit`, and `PencilKit`. |
| **Apple Local DB & Sync** | **PowerSync native Swift SDK** (Rust core) + **`PowerSyncGRDB`** (`GRDB` + `GRDBQuery`) | Instant `< 16 ms` reads/writes to local SQLite WAL with type-safe Swift queries and reactive SwiftUI views. |
| **Apple Media, Motion & Voice** | `AVPlayer` (`HEVC`), `AVAudioEngine`, `CoreHaptics`, **`rive-ios`**, lazy `RealityKit`, **`Sherpa-ONNX`** (`Kokoro-82M int8`) | Hardware-decoded `150 to 350 KB` loops under `2%` CPU, offline voice coach in basement gyms, and zero idle ML memory. |
| **Android App (Phone, Tablet, Wear OS)** | **Kotlin 2.x** + Coroutines / `Flow` + **Jetpack Compose** + **Material 3 Expressive** + Navigation 3 | True native Android feel (`MotionScheme.expressive()`, Predictive Back, Dynamic Color) rather than a stretched iOS clone. |
| **Android Local DB & Sync** | **PowerSync Kotlin SDK** + Jetpack **`Room`** (`integration-room`) | Reactive Kotlin `Flow` UI updates backed by local SQLite WAL with offline write queues and safe concurrent reads. |
| **Android Media, Motion & Voice** | `Media3 ExoPlayer` (`AV1`), `SoundPool`, `VibrationEffect.Composition`, **`rive-android`**, lazy **`Google Filament`**, **`Sherpa-ONNX`** (`Kokoro-82M int8`) | Smooth even on budget Android phones; `FeatureFitAI` ships via Play Feature Delivery so idle RAM stays under `90 MB`. |
| **Web Companion (PWA)** | **Next.js** (App Router) + **React 19** + **TypeScript** + **Tailwind CSS** + `@powersync/web` (`SQLite WASM` + `OPFS`) + `Rive WASM` | Installable Progressive Web App with true offline storage inside the browser's private file system (**OPFS** = Origin Private File System). |
| **Shared Pure Math Core** | Stateless **Rust** crate (`polymath-engine`, `< 400 KB`) via **`UniFFI`** (Swift XCFramework + Kotlin JNI) and **`wasm-bindgen`** (Web) | One single source of truth for deterministic math across all 6 devices, tested against `domain/test_vectors.json`. Never touches UI or SQLite I/O. |
| **Cloud Database & Auth** | **Supabase** (PostgreSQL 16 + **RLS** + Auth + Edge Functions) | **RLS** (Row Level Security) guarantees every database row is locked strictly to its owner at the database level. |
| **Bidirectional Sync** | **PowerSync Sync Service** (Postgres logical replication to client SQLite) | Streams exact slices (`Sync Buckets`) down to devices and uploads offline write queues automatically with retries. |
| **Cloud Services & Weather** | Supabase Edge Functions (Calendar sync, Weather proxy, Account billing) | Lightweight stateless functions with zero long-running background orchestration. |
| **Asset & Video CDN** | **Cloudflare R2** + **Apple Background Assets** + **Google Play Asset Delivery (`PAD`)** | Zero egress cost on video downloads; base app installs stay under `35 MB`. |

### What `polymath-engine` (Rust) Owns
Only pure, testable math functions (input JSON/structs -> output structs):
1. `0 to 100` Priority Score and 5 priority lenses (`Smart`, `Eisenhower`, `ICE`, `Frog`, `Quick`).
2. Habit streak math and **Never Miss Twice** forgiveness.
3. `"What now?"` duration and energy matcher.
4. Weekly **Adaptive TDEE** and ISSN macro targets (Mifflin-St Jeor / Katch-McArdle + 14-day smoothed trend weight).
5. **Digital Twin 12-float morph evolution** and monthly mirror calibration nudges.
6. `Home / Gym / Travel` Movement Equivalence Swap and `MEV / MAV / MRV` volume readiness.
7. 4-Night Skin Cycling schedule and active ingredient conflict guard (`Retinol`, `AHA/BHA`, `Benzoyl Peroxide`, `Vitamin C`).
8. Reality-based strength `e1RM` double progression, expected-vs-actual auto-recalibration, muscle-wise weekly progress, 28-day EWMA goal-date forecast, and `+N days` missed-session drift.

### 1B. Multi-Platform Framework Choice (Max Native Feel + Max Code Reuse)

| Approach | Native Feel | Total Product Reuse | Why Chosen / Rejected |
| :--- | :--- | :--- | :--- |
| **Locked: Native UI (`SwiftUI` + `Compose M3E` + `Next.js`) + Shared `Rust` core + `PowerSync` + `Supabase` + `W3C Tokens` + 1 Rive/Blender kit** | `10 / 10` | `~65% to 70%` | Full first-class Liquid Glass, `FoundationModels`, `FamilyControls`, `PencilKit`, Apple Watch, M3E Predictive Back, Wear OS, and Web WASM. Thin ~30% declarative UI per OS. |
| **Close Alt: `Kotlin Multiplatform` (KMP logic-only) + Native `SwiftUI` / `Compose`** | `10 / 10` | `~75% to 80%` (iOS/Android) | Viable if you prefer writing shared ViewModels/repos in Kotlin instead of Rust. Trade-off: `+4 to 6 MB` iOS binary and Swift interop via `SKIE`. |
| **Rejected: `Flutter` / Compose Multiplatform shared UI** | `6 / 10` | `~85%` | Custom canvas UI misses Liquid Glass, native Watch/Wear OS, `PencilKit`, `FamilyControls`, and M3E Predictive Back feel. |
| **Rejected: `React Native`** | `6 / 10` | `~80%` | JS bridge overhead (`40 to 60 MB` RAM) hurts `< 250 ms` launch, `120 FPS` gestures, `Vision 3D` / `MediaPipe` CV pipelines, and still needs native Swift/Kotlin for Watch, Wear OS, Widgets, Live Activities, and Zen shields. |

---

## 2. High-Level Design (HLD)

```text
+---------------------------------------------------------------------------------+
| 6 NATIVE CLIENT SURFACES                                                        |
|  iPhone/iPad/Mac/Watch (SwiftUI) | Android/Wear OS (Compose M3E) | Web (Next.js)|
+------------------------------------+--------------------------------------------+
                                     |
        +----------------------------+----------------------------+
        v                            v                            v
+------------------+   +---------------------------+   +--------------------------+
| Local OS Bridges |   | polymath-engine (Rust)    |   | Feature Assets & AI      |
| HealthKit/Health |   | Pure math (< 400 KB)      |   | On-Device LLM            |
| EventKit/Cal     |   | UniFFI + WASM             |   |  (Apple FM / Gemini Nano)|
| Zen App Shield   |   | Priority, TDEE, Twin math |   | Kokoro-82M (lazy 28 MB)  |
| Photo Vault (Bio)|   | Swap graph, Care guard    |   | HEVC/AV1 loops (LRU)     |
+------------------+   +---------------------------+   +--------------------------+
                                     |
                                     v
+---------------------------------------------------------------------------------+
| DUAL LOCAL SQLITE (WAL mode, 0ms instant UI reads and writes)                   |
|  polymath_ref.sqlite  (read-only, < 3 MB, FTS5: 800+ lifts, IFCT 2017, USDA)    |
|  polymath_user.sqlite (read-write, synced by PowerSync)                         |
+------------------------------------+--------------------------------------------+
                                     |  (Bidirectional TLS stream + write queue)
                                     v
+---------------------------------------------------------------------------------+
| SUPABASE + POWERSYNC CLOUD BACKEND                                              |
|  PowerSync Sync Service  <-->  PostgreSQL 16 (RLS, UUIDv7, Auth, Storage)       |
|  Edge Functions (Calendar sync, Weather proxy, subscription entitlements)         |
+---------------------------------------------------------------------------------+
```

### Five Core Runtime Pipelines

1. **Instant Write Loop (`< 16 ms`):** User taps a task or logs a gym set -> writes straight into `polymath_user.sqlite` (WAL mode) -> reactive `GRDBQuery` / `Flow` updates the screen on the next frame -> `CoreHaptics` / `VibrationEffect` + micro-varied sound plays -> PowerSync uploads the queued mutation in the background when online.
2. **Tiered AI Routing (`\$0` Local First):** Simple parsing (`"Gym tomorrow 6pm"`), short `"What now?"` nudges, and meal-text extraction hit **Apple `FoundationModels`** or **Android Gemini Nano (`AICore`)** on-device for `\$0` and zero network delay.
3. **Zero-Bloat Delivery:** Base app installs contain only `< 35 MB` (icons, 4 canopies, Zen pebble, `1.2 MB` sound bank, `< 200 KB` Rive Twin, `< 3 MB` `polymath_ref.sqlite`). Top 50 starter lifts prefetch quietly on Wi-Fi; extra location packs, the user's matched body-build video tier, and `Kokoro-82M` voice weights download on demand into a `150 MB` LRU cache (least recently used clips clear after 60 days).
4. **Local-First Health & Calendar Privacy:** Raw heart rate streams, sleep samples, and private calendar event descriptions stay strictly inside Apple `HealthKit` / `EventKit` or Android `Health Connect` / `CalendarContract`. Only lightweight derived states (such as `workout_done = true` or `free_window_mins = 66`) enter Polymath sync.
5. **Biometric Photo Vault:** Daily Ghost Overlay check-in photos never touch SQLite. They stay inside an encrypted local vault gated by Face ID / `BiometricPrompt`, with optional Wi-Fi-only end-to-end encrypted backup.

---

## 3. Low-Level Design (LLD)

### A. Canonical Database Schema (`polymath_user.sqlite` & Postgres)

All tables use **UUIDv7** primary keys (time-ordered unique IDs so offline inserts from phone and Watch merge cleanly without collisions), `user_id`, `updated_at`, and soft `deleted_at` flags.

| Table | Key Columns | Conflict / Sync Strategy |
| :--- | :--- | :--- |
| **`tasks`** | `id, title, cue, priority_band, score, due_at, est_mins, goal_id, status, updated_at` | Field-level Last-Write-Wins (newest timestamp wins). |
| **`habits`** | `id, title, target_per_week, current_streak, color_token, linked_goal_id, health_auto_match` | Field-level Last-Write-Wins. |
| **`habit_logs`** | `id, habit_id, log_date, completed, source` (`manual`, `fit`, `health`) | **Append-only** unique `(habit_id, log_date)`. Safe offline across devices. |
| **`goals`** | `id, title, target_date, pace_state, color_token, linked_habit_id` (max 3 active) | Field-level Last-Write-Wins. |
| **`milestones`** | `id, goal_id, order_idx, name, focus_line, state` (`done`, `active`, `upcoming`) | Field-level Last-Write-Wins. |
| **`equipment_profiles`** | `id, name` (`Home`, `Gym`, `Travel`), `weekday_defaults_json, tools_json, quiet_mode` | Field-level Last-Write-Wins. |
| **`workout_sessions`** | `id, started_at, ended_at, location_profile_id, muscle_targets_json, readiness_score` | Append-only session row + end-time patch. |
| **`workout_sets`** | `id, session_id, exercise_id, set_idx, expected_kg, expected_reps, kg, reps, rpe, rir, e1rm, tempo, completed_at` | **Append-only** rows so Watch + phone offline sets never overwrite each other. |
| **`muscle_readiness`** | `muscle_id, last_trained_at, weekly_sets, recovery_pct, zone_state` | Derived locally by `polymath-engine` from `workout_sets` + sleep/HRV. |
| **`body_twin_profile`** | `user_id, build_tier` (`lean`, `balanced`, `broader`), `sex_variant`, `morph_12_json`, `calibrated_at` | Stores the exact 12 normalized floats (`0.0 to 1.0`). |
| **`twin_history`** | `id, week_start, morph_12_json, trend_weight_kg, source` (`auto`, `photo`, `sculpt`) | **Append-only** weekly snapshot powering `Day 1 -> Today` scrubber. |
| **`nutrition_logs`** | `id, log_date, meal_slot, food_ref_id, grams, kcal, macros_json, micros_json` | Append-only event rows. |
| **`weight_logs`** | `id, logged_at, raw_kg, trend_ema_kg, source` | Append-only; `trend_ema_kg` computed by `polymath-engine`. |
| **`tdee_state`** | `user_id, adaptive_kcal, confidence, target_delta_kcal, updated_at` | Recomputed weekly by `polymath-engine`. |
| **`zen_sessions`** | `id, started_at, duration_mins, mode, rhythm, distractions_avoided` | **Local-only table** (optional aggregate sync). |
| **`care_products`** | `id, name, category, active_classes_json, pao_months, opened_at, slot` (`am`, `pm`, `hair`) | Field-level Last-Write-Wins (user bottle shelf + PAO expiry). |
| **`care_logs`** | `id, log_date, period` (`am`, `pm`, `hair`), `step_id, completed_at, scalp_timer_secs` | **Append-only** logs so routine checks never collide offline. |

### B. PowerSync Priority Sync Buckets
- **Bucket 0 (`today_core`, `< 50 KB`, loads first):** Active `tasks`, `habits`, last 14 days of `habit_logs`, active `goals` & `milestones`, `equipment_profiles`, `body_twin_profile`, `tdee_state`, `care_products`, and last 14 days of `care_logs`.
- **Bucket 1 (`recent_30d`):** Last 30 days of `workout_sessions`, `workout_sets`, `nutrition_logs`, `weight_logs`, and `twin_history`.
- **Bucket 2 (`archive_history`):** Older history pulled quietly in background only after app is interactive.

### C. Client Module Graph & State Pattern
- **Swift Package Manager (Apple):** `PolymathCore`, `PolymathEngineFFI`, `FeatureDo`, `FeaturePlan`, `FeatureFit`, `FeatureFitAI` (lazy), `FeatureZen` (extension targets).
- **Gradle + Dynamic Feature Modules (Android):** `:core:common`, `:core:data`, `:core:engine`, `:feature:do`, `:feature:plan`, `:feature:fit`, `:feature:fit-ai` (on-demand dynamic feature), `:feature:zen`.
- **Strict isolation rule:** Feature modules never import one another. They communicate strictly through SQLite tables and typed deep-link routes (`polymath://plan/goals`, `polymath://fit/train`).
- **UI state pattern:** Unidirectional `@Observable` ViewModels on SwiftUI and `StateFlow` MVI (`Intent -> Reducer -> State`) on Compose.

### D. Security & Privacy Guardrails
- **Auth & RLS:** Every Postgres table enforces `auth.uid() = user_id`.
- **Local-First Calendar & Health:** Calendar and Health tokens stay strictly inside OS frameworks (`EventKit` / `HealthKit` / `Health Connect` / `CalendarContract`) on device.
- **Biometric Photo Vault & Privacy:** Ghost Overlay check-in photos are encrypted locally behind Face ID / `BiometricPrompt`. All voice coaching and posture analysis run 100% offline.

---

## 4. Complete Apple Native SDK & API Blueprint (19 Frameworks)

Targeting **iOS 26 / iPadOS 26 / macOS 26 / watchOS 26** so Polymath feels like a first-party Apple Design Award app.

| # | Apple Framework / API | Exact Role in Polymath | Smooth UX Benefit |
| :--- | :--- | :--- | :--- |
| 1 | **`SwiftUI` + Liquid Glass** (`GlassEffectContainer`, `glassEffectID`, `matchedGeometryEffect`, `navigationTransition(.zoom)`) | Floating 3-pill nav capsule, morphing sheets, and shared-element hero transitions (`Do` row to `Fit`, `Body Twin` to Exercise 1). | Silky 120 FPS ProMotion motion matching iOS 26 system physics automatically. |
| 2 | **`FoundationModels`** (`@Generable` structured outputs) | Offline natural-language quick capture, task breakdown, and gentle morning note parsing right on Apple Intelligence hardware. | `\$0` cloud cost, instant offline response, full user privacy. |
| 3 | **`AlarmKit`** | Schedules prominent Lock Screen, Dynamic Island, and StandBy timers for `Fit` rest completion and `Zen` session end. | Breaks reliably through Silent switch and Focus modes so you never miss a set. |
| 4 | **`ActivityKit`** (Live Activities) | Live countdown in Dynamic Island and Lock Screen for active Focus session and active gym rest timer (`-15s/+15s/Skip`). | Zero app switching needed while lifting or focusing. |
| 5 | **`AppIntents`** (Siri, Shortcuts, Spotlight, Action Button, `ControlWidget`) | `"Hey Siri, what should I do for 30 minutes?"`, Control Center `Start Zen` toggle, Action Button quick voice capture, Spotlight task indexing. | Capture or start focus from anywhere on the phone in 1 second. |
| 6 | **`WidgetKit`** | Interactive Home Screen and Lock Screen widgets (`Habits`, `Focus 3`, `Week load`) powered directly by `AppIntents`. | Check off a run or task right from the Home Screen without launching the app. |
| 7 | **`FamilyControls` + `ManagedSettings` + `DeviceActivity` + `FocusFilterIntent`** | Native Screen Time shielding during `Zen`, custom organic Mindful Pause shield extension, and Focus Filter hiding noisy alerts while keeping VIP calls. | Real OS-level app blocking with zero hacks or VPN workarounds. |
| 8 | **`HealthKit` + `WorkoutKit` + `WatchConnectivity`** | Live Watch `HKWorkoutSession` + `HKLiveWorkoutBuilder`, `WorkoutKit` structured plan push, `HKObserverQuery` reads (`Sleep`, `HRV`, `RHR`, `Weight`), writes `mindfulSession` & `food` nutrients. | Closes Apple Fitness rings automatically and adapts `Fit` workouts to real recovery. |
| 9 | **`EventKit`** | Two-way Apple Calendar sync (`Plan -> Day` slots write real calendar blocks and read busy gaps). | One-tap `Slot 11:00` immediately reserves the window on your real calendar. |
| 10 | **`CoreHaptics` (`.ahap`) + `AVAudioEngine` + `AVAudioSession` (`.duckOthers`)** | Custom tactile waveforms (bumper thump on logged set, crown detent on ruler, rising breath swell) + 8 pitch-varied clips + smooth Spotify/Apple Music ducking for `Kokoro-82M`. | Tactile satisfaction without drowning out workout music. |
| 11 | **`Vision` (`VNDetectHumanBodyPose3DRequest`)** | 30 FPS on-device 3D joint tracking on the Neural Engine for real-time Posture Coach AND Private 2-Photo Digital Twin silhouette matching. | Zero cloud video uploads; accurate meter-scale joint angle feedback. |
| 12 | **`BackgroundAssets`** (Apple-Hosted Asset Packs, replacing deprecated `ODR`) | Delivers `Essential` `< 35 MB` base, quiet Wi-Fi `Prefetch` starter 50 clips, and `On-Demand` body-build video tiers + `Kokoro-82M` weights. | Tiny App Store download and zero deprecated `ODR` risk ahead of 2027. |
| 13 | **`PencilKit` + `VisionKit`** (iPadOS) | Full-bleed paper handwriting canvas with Apple Pencil Pro squeeze palette and on-device OCR snapping handwritten lines into tasks or habits. | Feels genuinely like writing on paper with instant digital structure. |
| 14 | **`Metal` + `MeshGradient`** | Living 120 FPS canopy light gradients and soft organic dusk-slate Zen mineral pebble shader. | Rich organic atmosphere at minimal GPU cost; auto-pauses in Low Power Mode. |
| 15 | **`RealityKit` + `QuickLook`** | Lazy-loaded 3D `MPFB2` Character Creator Sculpt modal and optional `.usdz` living-room AR trainer opened only on explicit tap. | Releases all 3D GPU memory immediately when closed. |
| 16 | **`LocalAuthentication`** | Face ID / Touch ID lock protecting the Daily Check-in Ghost Overlay Photo Vault. | Sensitive body photos stay strictly private. |
| 17 | **`AuthenticationServices` + `StoreKit 2`** | Sign in with Apple, Passkeys, and native subscription billing + family sharing / intro trials. | 1-tap trusted sign-in and smooth native purchase sheet. |
| 18 | **macOS & watchOS Native APIs** | **Mac:** `MenuBarExtra` (`Cmd+Shift+P`), `UNNotificationCategory` inline `Done / Snooze` actions, Force Touch trackpad detents. **Watch:** `Digital Crown` weight dial, Double Tap to finish set, Smart Stack widgets. | Desk-native speed on Mac and completely phone-free lifting on Watch. |
| 19 | **`WeatherKit` + `Vision` Text Recognition** | Live `UV Index`, `Humidity`, and weather conditions (`WeatherService.shared.weather(for:)` with Apple Weather attribution) for `Polymath Care` cues, plus offline INCI bottle label scanning. | Context-aware SPF, barrier, and wash-day guidance with zero cloud image upload. |

---

## 5. Complete Android Native SDK & API Blueprint (19 Frameworks)

Targeting **Android 15 / 16 / 17 + Wear OS** with 1-to-1 feature parity and authentic **Material 3 Expressive** craft.

| # | Android / Jetpack Framework | Exact Role in Polymath | Apple Parity Counterpart |
| :--- | :--- | :--- | :--- |
| 1 | **Jetpack Compose + Material 3 Expressive + Navigation 3** | `MotionScheme.expressive()` spring physics, floating pill nav, **`SharedTransitionLayout` + `sharedBounds`**, and **Predictive Back** drag-to-shrink preview. | `SwiftUI` + Liquid Glass + `matchedGeometryEffect` |
| 2 | **Android 16 Live Updates** (`NotificationCompat.ProgressStyle` promoted ongoing) | Live status bar chip and lock screen progress bar for Focus countdown, `Fit` rest timer (`-15s/+15s/Skip`), and Zen status. | `ActivityKit` Dynamic Island & Live Activities |
| 3 | **Gemini Nano (`AICore`) + ML Kit GenAI** (`Prompt API`, `Summarizer`) | Offline `\$0` natural-language task capture, meal-text extraction, and local daily note summaries when supported hardware is present. | `FoundationModels` (`@Generable`) |
| 4 | **`ShortcutManagerCompat` + `TileService` + Jetpack `Glance`** | Dynamic app shortcuts, Quick Settings `Start Zen` tile, and interactive Material 3 Home Screen widgets (`Habits`, `Focus 3`, `Week load`). | `AppIntents`, `ControlWidget` & `WidgetKit` |
| 5 | **`Health Connect` (`v1.1+` & Android 16 FHIR) + `WorkManager`** | Two-way workouts, `HeartRateRecord`, `SleepSessionRecord`, `HeartRateVariabilityRmssdRecord`, `WeightRecord`, `NutritionRecord`, and `MindfulnessSessionRecord` batched every 6h. | `HealthKit` + `HKObserverQuery` |
| 6 | **Wear OS (`Wear Compose M3`, `Health Services ExerciseClient`, Tiles, Complications, Data Layer API)** | Standalone circular `#0B0D12` gym logger, live wrist heart rate, rest-end triple vibration pulses, and offline sync queue to phone. | watchOS `HKWorkoutSession` + `Digital Crown` |
| 7 | **`CalendarContract` + Google Calendar API** | Two-way sync reading busy gaps and placing `Plan -> Day` time blocks directly onto the user's real calendar. | `EventKit` |
| 8 | **Play-Compliant `Zen` Shield (Zero `AccessibilityService`)** | `UsageStatsManager` (runs ONLY during active Zen while screen is on; pauses on `ACTION_SCREEN_OFF`) + `SYSTEM_ALERT_WINDOW` mindful pause + `NotificationListenerService` local digest + Priority DND. | `FamilyControls` + `ManagedSettings` + `FocusFilterIntent` |
| 9 | **MediaPipe Pose Landmarker (GPU Delegate) + `CameraX`** | 30 FPS on-device 33-keypoint 3D Posture Coach + Private 2-Photo Digital Twin silhouette matching. | `Vision` (`VNDetectHumanBodyPose3DRequest`) |
| 10 | **`VibrationEffect.Composition` + `SoundPool` + `AudioManager` (`AUDIOFOCUS_GAIN_TRANSIENT_MAY_DUCK`)** | Synchronized `PRIMITIVE_TICK`, `PRIMITIVE_CLICK`, `PRIMITIVE_THUD`, `PRIMITIVE_SLOW_RISE` + low-latency sound bank + smooth music ducking for `Kokoro-82M`. | `CoreHaptics` + `AVAudioEngine` + `.duckOthers` |
| 11 | **Play Feature Delivery + Play Asset Delivery (`PAD`)** | Splits heavy `FeatureFitAI` dynamic code module out of `< 35 MB` base `.aab`; `Fast-follow` delivers starter 50 clips; `On-Demand` delivers body-build tiers & voice model. | Apple `BackgroundAssets` |
| 12 | **Jetpack `Ink` (`androidx.ink`)** | Low-latency predicted stylus canvas for Android tablets turning handwritten lines into tasks and habits. | `PencilKit` + `VisionKit` |
| 13 | **Compose `RuntimeShader` (AGSL)** | 120 Hz GPU canopies and organic dusk-slate Zen mineral pebble shader; drops cleanly to static art on Battery Saver. | `Metal` + `MeshGradient` |
| 14 | **Google `Filament`** | Lazy-loaded `.glb` 3D `MPFB2` Sculpt Creator & 360 viewer; releases native GPU buffers immediately on close. | `RealityKit` + `QuickLook` |
| 15 | **`BiometricPrompt` + Android Keystore (`EncryptedFile`)** | Fingerprint / Face biometric gate encrypting the Daily Check-in Photo Vault on device. | `LocalAuthentication` |
| 16 | **`Credential Manager` + Google Play Billing v7+** | Unified Passkeys + Sign in with Google + native subscription handling. | `AuthenticationServices` + `StoreKit 2` |
| 17 | **`AlarmManager` (`setAlarmClock`)** | Exact reliable rest-end and Focus-end alarms unaffected by Doze throttling. | `AlarmKit` |
| 18 | **`WindowSizeClass` + Jetpack `WindowManager`** | Adaptive split-pane layouts for Android tablets and foldables (`Do` + `Plan` side by side when unfolded). | iPadOS `NavigationSplitView` / Stage Manager |
| 19 | **Weather REST API + `ML Kit` Text Recognition v2** | Live `UV Index`, `Humidity`, and `AQI` for `Polymath Care` daily cues (plus offline INCI bottle ingredient parsing). | `WeatherKit` + `Vision` Text Recognition |

---

## 6. Monorepo Folder Layout (Ready for Stage 1)

`/Users/divyansh/Personal/polymath` remains completely empty until Stage 1 approval. Once approved, we scaffold this clean monorepo:

```text
polymath/
  apps/
    apple/                    # Swift 6 + SwiftUI (iOS, iPadOS, macOS, watchOS)
      Packages/               # PolymathCore, FeatureDo, FeaturePlan, FeatureFit, FeatureFitAI, FeatureZen
      Extensions/             # Widgets, LiveActivities, ZenShield, FocusFilter, BackgroundAssets
    android/                  # Kotlin 2 + Compose M3E (Phone, Tablet, Wear OS)
      core/                   # common, data (Room+PowerSync), engine (UniFFI)
      feature/                # do, plan, fit, fit-ai (Dynamic), zen
      wear/                   # Wear OS standalone companion
    web/                      # Next.js 15/React 19 PWA (@powersync/web + OPFS)
  crates/
    polymath-engine/          # Pure stateless Rust math core (< 400 KB) + UniFFI + WASM
  tokens/
    polymath.tokens.json      # W3C DTCG single source of truth -> Swift, Kotlin, CSS
  domain/
    test_vectors.json         # Parity tests run on Swift, Kotlin, Rust, and TypeScript
  factory/
    blender/                  # CC0 MPFB2 Golden Rig + 12 morph targets + render_exercise.py
    qa/                       # Gemini Vision 4-frame contact sheet QA verifier
    db/                       # polymath_ref.sqlite builder (free-exercise-db, IFCT 2017, USDA)
  supabase/
    migrations/               # PostgreSQL 16 schema + RLS policies
    powersync/                # Declarative Sync Rules (Buckets 0, 1, 2)
    functions/                # Calendar sync, Weather proxy, subscription entitlements
  docs/                       # Plans 1 through 9
```

---

## 7. Quality, Testing & CI Release Gates

1. **Cross-Platform Parity Suite:** Every PR runs `domain/test_vectors.json` through Rust, Swift, Kotlin, and TypeScript. Zero drift allowed on Priority Score, streaks, Adaptive TDEE, or Digital Twin morph math.
2. **Offline Chaos Tests:** Automated PowerSync tests disconnect network mid-workout, log 20 sets across phone and Watch simultaneously, reconnect, and verify zero lost rows.
3. **Hard Binary & Performance Gates:**
   - Base install `< 35 MB` (`iOS .ipa` / `Android .aab`).
   - Cold launch to interactive `Do` `< 250 ms` (mid-range) / `< 400 ms` (budget Android).
   - Tap-to-check `< 16 ms` (`1` frame).
   - Idle RAM `< 90 MB`; peak gym RAM (with Voice + Posture AI) `< 280 MB`.
   - Dropped frames `< 1%` across 60/120 Hz scroll and pillar transitions.
4. **Store Compliance Check:** Static CI check blocks Android `AccessibilityService` imports and legacy Apple `ODR` APIs automatically.
