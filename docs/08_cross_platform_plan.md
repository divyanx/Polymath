# Polymath Cross-Platform Native Plan (6 Surfaces, One Identity)

This document defines how Polymath keeps one unmistakable visual identity, sound set, and data model while feeling 100% native on every device:
- iPhone (iOS 26)
- iPad (iPadOS)
- Mac (macOS)
- Apple Watch (watchOS)
- Android phone, tablet, and Wear OS
- Web companion (desktop and mobile browser)

We do **not** wrap a website inside a phone shell.
Instead, we share design tokens, art, motion files, sound clips, and offline-first sync, and we build thin native UI shells for each platform.

---

## 1. Shared Core + Native Shell Architecture

```text
+-------------------------------------------------------------------------+
|  SHARED ASSETS & SPEC (Single Source of Truth)                          |
|  tokens/polymath.tokens.json  (colors, type, spacing, radii, springs)   |
|  art/                         (studio canopy + Fit 3D renders)          |
|  motion/*.riv                 (Rive state machines, 3x-5x smaller)      |
|  audio/                       (8 micro-varied clips per gesture)        |
|  domain/test_vectors.json     (streak math, Never Miss Twice, What Now) |
+-----------------------------------+-------------------------------------+
                                    |
        +---------------------------+---------------------------+
        v                           v                           v
+---------------+          +----------------+          +----------------+
|  APPLE SHELL  |          | ANDROID SHELL  |          |   WEB SHELL    |
|  SwiftUI 6    |          | Jetpack Compose|          | Next.js/React  |
|  iPhone/iPad/ |          | M3 Expressive  |          | Tailwind + PWA |
|  Mac/Watch    |          | Phone/Wear OS  |          | Framer Motion  |
+-------+-------+          +--------+-------+          +--------+-------+
        |                           |                           |
        v                           v                           v
+---------------+          +----------------+          +----------------+
| Local SQLite  |          |  Local SQLite  |          | SQLite (WASM)  |
|  (PowerSync)  |          |   (PowerSync)  |          | + OPFS cache   |
+-------+-------+          +--------+-------+          +--------+-------+
        |                           |                           |
        +---------------------------+---------------------------+
                                    |
                                    v
+-------------------------------------------------------------------------+
|  SHARED BACKEND (Replaces iOS-only CloudKit)                            |
|  Supabase PostgreSQL + Row Level Security + Unified Auth                |
|  PowerSync bidirectional sync (Postgres logical replication -> SQLite)  |
|  Edge Functions: Calendar sync, Weather proxy, Account & subscription    |
+-------------------------------------------------------------------------+
```

### Why We Replaced CloudKit
Apple CloudKit works well across iPhone, iPad, Mac, and Watch, but it does **not** give Android or Web reliable offline-first sync.
Using **Supabase** (managed PostgreSQL database with built-in sign-in and per-user security rules) plus **PowerSync** (a sync layer that streams Postgres updates into a local SQLite database on each device) solves all 6 surfaces with one backend:
- **0ms instant taps:** Every read and write hits local SQLite first. Logging a gym set in a basement or checking a task on a flight always succeeds immediately.
- **Reliable background sync:** PowerSync queues local writes while offline and syncs cleanly when the network returns using **Last-Write-Wins** (the newest timestamp wins for simple field edits) plus ordered mutation queues for workout logs.
- **One account everywhere:** Apple Sign-In, Google Sign-In, Passkeys, and Email all link to one Polymath user ID.
- **Native health and calendar stay local:** HealthKit and EventKit stay on Apple. Health Connect and Google Calendar stay on Android. Only lightweight completion states (for example, `workout_done = true`) sync to Polymath.

### Shared Token Pipeline (`tokens/polymath.tokens.json`)
One JSON file written in the **W3C DTCG format** (the standard open format for design tokens) exports native constants during build:
- **Apple:** `PolymathTokens.swift` (`Color`, `Font`, `Animation.spring`, `CHHapticEvent` specs).
- **Android:** `PolymathTheme.kt` (`MaterialExpressiveTheme`, `MotionScheme.expressive()`, `VibrationEffect.Composition` specs).
- **Web:** `tokens.css` (CSS custom properties and Tailwind theme extension).

### Shared Logic Parity (`domain/test_vectors.json`)
Streak counting, **Never Miss Twice** forgiveness (missing 1 day pauses instead of destroying a streak), `"What now?"` scoring, and Adaptive TDEE / Skin Cycling rules share one canonical JSON test suite.
Swift, Kotlin, and TypeScript implementations must pass every test vector before release so every platform shows the exact same numbers.

---

## 2. Native Adaptation Matrix (6 Surfaces)

Every platform keeps the same **Sculptural Daylight & Prism** identity (pure crisp white `#FFFFFF` for `Do`/`Plan`, studio obsidian `#0B0D12` for `Fit`, Cobalt `#2563EB`, Amber `#D97706`, Coral-Ember `#FF5A36`, Emerald-Teal `#10B981`, and the shared open-ring logo mark).
Only the OS controls, gestures, and system hooks adapt so each device feels handcrafted by that platform's best team.

| Platform | Primary UI & Navigation | Native OS Integrations | Haptics & Sound | Unique Surface Strength |
| :--- | :--- | :--- | :--- | :--- |
| **iPhone** (iOS 26, SwiftUI) | Floating Liquid Glass 3-pill tab capsule (`Do`, `Plan`, `Fit`) + round `+` quick-add button. Overlapping rounded task sheet below the living canopy art. | Dynamic Island & Lock Screen Live Activities (focus timer, rest countdown). Interactive WidgetKit home widgets. Action Button / Control Center capture. Siri & AppIntents. HealthKit + EventKit. | `CoreHaptics` `.ahap` custom waveforms. Low-latency AVAudioEngine with 8 pitch-varied clips per action. Respects Silent switch. | Fastest one-hand daily habit check, `"What now?"` picker, and gym rest timer. |
| **iPad** (iPadOS, SwiftUI) | Multi-column `NavigationSplitView` (`Do` list on left, clean paper canvas or `Plan` timeline on right). Stage Manager window resizing. | **Apple Pencil (`PencilKit`)** handwriting canvas with on-device OCR converting handwritten lines directly into habits or tasks. Pencil Pro squeeze tool palette. Full keyboard shortcuts (`Cmd+N`, `Cmd+K`). | Pencil hover visuals + subtle iPad haptic/audio confirmation when handwriting turns into a task row. | Clean paper feel: write naturally with a stylus and let lines snap into structured tasks. |
| **Mac** (macOS, SwiftUI) | Translucent native sidebar (`Do`, `Plan`, `Fit`). 2-pane Focus + Schedule workspace. Calm `Today in Fit` studio preview card. | **Menu Bar quick capture + live timer (`Cmd+Shift+P`)**. Global command bar (`Cmd+K`). Native interactive macOS notifications (`Done / Snooze`). Trackpad alignment detents. | Force Touch trackpad subtle click detents when dragging blocks onto the time ruler. Soft macOS audio cues (respects system alert volume). | Deep desk work: time-blocking, goal planning, and fast capture without leaving your flow. |
| **Apple Watch** (watchOS, SwiftUI) | High-contrast dark gym logger and crisp habit ring glance. Edge-aligned large touch targets for sweaty fingers. | **Digital Crown** weight and rep dial. Double Tap gesture to complete current set. Smart Stack Live Activity & complications for active rest timer and next habit. | Taptic Engine silent wrist pulses on rest end and set confirmation (no phone needed in the gym). | Phone-free lifting: adjust weight with the crown and tap once to start rest. |
| **Android** (Kotlin, Jetpack Compose, M3 Expressive) | True native **Material 3 Expressive** 3-tab floating pill navigation bar (`Do`, `Plan`, `Fit`) + rounded-squircle spring FAB + predictive back gesture. Tonal surface cards (never faking iOS Liquid Glass). | **Android 16 Live Updates** (status bar pill & lock screen progress for focus timer, gym rest, and Zen status). **Glance** interactive home widgets. **Health Connect** auto-sync. Google Calendar sync. Stylus ink on Android tablets. | `VibrationEffect.Composition` (`PRIMITIVE_TICK`, `PRIMITIVE_CLICK`, `PRIMITIVE_THUD`). Synchronized with `MotionScheme.expressive()` springs. SoundPool low-latency audio bank. | Full parity with iPhone while honoring Material 3 Expressive motion, back gestures, and Dynamic Color accents. |
| **Wear OS** (Wear Compose Material 3) | Circular `TransformingLazyColumn` + edge-hugging bottom confirm button. High-contrast `#0B0D12` obsidian face with `#FF5A36` coral rings. | Wear OS Tile for today's habits and active workout start. Complication slot for remaining focus anchors. Local Health Services heart rate. | Crisp wrist vibration pattern on rest end so users never check their phone between sets. | Glanceable standalone lifting and habit check on Android watches. |
| **Web** (Next.js / React, Tailwind, Rive WASM) | Clean desktop workspace (**Polymath Web Workspace**) with habits, today's focus list, daylight energy peak, and Fit snapshot. Responsive single-column mobile web layout. | Progressive Web App (**PWA**, installable from the browser with offline **SQLite WASM + OPFS** storage). Global `Cmd+K` command bar. Drag-and-drop weekly time-blocking. Browser focus timer alerts. | Web Audio API procedural sound voices (auto-unlocked on first gesture, toggleable). Subtle spring CSS / Framer Motion transforms. | Best surface for weekly planning, reviewing training logs, and managing habits on any browser. |

---

## 3. Shared Animation & Media Delivery Across Platforms

- **Rive (`.riv`) interactive state machines:** One binary file per micro-interaction (habit check morph, prism momentum ring, focus dial, rest completion ripple) loads natively in `rive-ios`, `rive-android`, and `rive-react` (WASM).
- **Atmospheric canopy art + live shaders:** High-craft studio canopy artwork pairs with native GPU light layers: SwiftUI `MeshGradient` + Metal shader on Apple, Compose `RuntimeShader` (AGSL) on Android 13+, and GPU-composited CSS transforms on Web.
- **Audio packaging:** Export each clip in three tiny platform-native formats from one master WAV source: `.caf` (Apple), `.ogg` (Android), and `.webm` (Web). Total audio bank budget stays under `1.2 MB` per app.
- **Motion safety:** Every platform checks the OS Reduced Motion setting (`accessibilityReduceMotion`, `TRANSITION_ANIMATION_SCALE`, `prefers-reduced-motion`). When enabled, spring bounces and floating parallax stop and switch to crisp `180ms` opacity fades.

---

## 4. Three-Phase Build Roadmap

Keep `/Users/divyansh/Personal/polymath` empty until design and scope are approved. Once approved, build in three focused phases:

1. **Phase 1: Foundation + iPhone & Apple Watch**
   - Set up Supabase Postgres schema, Row Level Security, and PowerSync rules.
   - Generate `tokens/polymath.tokens.json` exporter and finalize Rive `.riv` + master sound bank.
   - Build native iPhone app (`Do`, `Plan`, `Fit`, `Zen`, Dynamic Island, Widgets, HealthKit, EventKit) and Apple Watch gym logger.
   - Ship core free tier plus optional Pro sync & `Fit` AI coaching tier.

2. **Phase 2: iPad, Mac, and Web Companion**
   - Ship iPadOS Split View + `PencilKit` handwriting-to-task canvas.
   - Ship macOS native sidebar app + Menu Bar quick capture (`Cmd+Shift+P`).
   - Ship **Polymath Web Workspace** PWA (`Cmd+K`, drag-and-drop `Plan`, habits, Fit progress).

3. **Phase 3: Android and Wear OS**
   - Ship Kotlin + Jetpack Compose **Material 3 Expressive** Android app (Android 16 Live Updates, Glance widgets, Health Connect, tablet stylus) and Wear OS companion.
   - Expand workout library, adaptive meal catalogs, and regional calendar/health refinements.
