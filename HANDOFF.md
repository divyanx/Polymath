# Polymath v2 Handoff Brief

Use this document as the source of truth when starting Stage 1 implementation on your personal Mac.

## 1. Product scope (locked)

Strictly **3 pillars** inside one cohesive native app, plus **Zen** focus mode:

- **Do:** Today's habits (3-column Habit Pebble Grid with 7-day dots and streaks), Focus 3 anchors with quiet Sort lenses, auto-folded quiet/drifting tasks, momentum ring beside `28 December`, and `What now?` time-window picker.
- **Plan:** Three calm views switched via a frosted segmented pill:
  - `Day`: Daylight energy wave and borderless soft-tinted time capsules with 1-tap peak goal slotting.
  - `Week`: 7-day week rhythm curve, active day selector, warm amber rebalance banner, and anchor list.
  - `Goals` (`Horizons`): Borderless luminous white islands with 4-segment milestone capsule bars (no line steppers, no nested grey boxes), next step with soft color-matched `Slot` pill, linked habit, and `Shape next week`.
- **Fit:** Unified deep obsidian (`#090B10`) glass studio with 4 frosted segmented sub-tabs:
  - `Body`: Custom natural digital twin, 4-state muscle readiness hotspots (coral today, emerald fresh, slate resting, amber due/missed), `Progress` sheet with `This week / 4 weeks` rings and Body Sculpt sliders, and tactile Time-Scrub Horizon Dial (`Day 1`, `Today`, `+3 mo`, `+6 mo`, `Goal`) with live `+N days` missed-day drift.
  - `Workout`: Full-bleed exercise loop, swipe between exercises, Posture Coach camera mode (full-bleed squat viewfinder, live joint skeleton, `Depth / Torso / Tempo` glass tiles, matching room swaps), dynamic Epley e1RM + RIR progression, rest timer, and Exercise Detail sheet.
  - `Fuel`: Sculpted Equilibrium Arc, 3 borderless obsidian glass macro cards with glowing bottom progress bars (zero lines crossing numerals), 5 open micronutrient rings, warm amber dinner fix bar, borderless meal rows, and full interactive `Log meal` sheet (`IFCT` Indian + `USDA` global foods, natural-language parser, plate camera, barcode).
  - `Care`: Minimal AM/PM skincare and hair/scalp tracker, 4-night Skin Cycling, deterministic active conflict guard (`Retinol + AHA/BHA`, `Retinol + Benzoyl Peroxide`, `Vitamin C + Retinol`), WeatherKit/REST cues, 3-minute leave-on wash countdown timer, and `Bottle shelf` modal. (Tracker only, never medical diagnosis.)
  - `Check-in`: 14-day smoothed EMA trend weight curve with inline weigh-in dial, frosted `Body / Skin / Hairline` segmented pill, Before/After drag-compare slider, and private local Ghost Overlay Camera Vault.
- **Zen:** Duration picker (`25 / 45 / 60 min`), `Mindful pause` (5s breath before opening) vs `Deep lock` (live end time seal), distracting app shield, alert holding with VIP passthrough, breathing pebble screen, and post-session notification digest.

**Permanently removed:** All AI agent features, `Crew`, approval queues, Telegram, Notion, and external agent orchestration. Keep the app calm, personal, and local-first.

## 2. Strict visual and copy laws

Never violate these rules in code, UI, or copy:

- **Borderless Tonal Glass & Open Space:** Zero wireframe card borders (`1px solid`), zero horizontal row divider lines (`border-top`, `border-bottom`, `divide-y`), zero left-border callout bars, and zero underlined tab bars.
  - Light Silk (`Do`, `Plan`, iPad, Mac, Web): `#F5F6FA` canvas (`#F2F6FC` on Android), `#FFFFFF` luminous squircles with soft ambient shadow, `rgba(15,23,42,0.042)` soft tints.
  - Dark Obsidian Glass (`Fit`, dark sheets): `#090B10` canvas bathed in subtle top radial mood glows, translucent frosted glass gradient cards with top `inset` catchlight only.
  - Navigation: Rounded-full frosted segmented pills inside content, floating liquid-glass bottom capsule with crisp icons + labels (`Do`, `Plan`, `Fit`) and pillar-harmonized `+` FAB (cobalt on `Do`, obsidian `#0D1117` on `Plan`, frosted dark `#1C212C` on `Fit`).
- **Typography:** Clean semibold geometric sans everywhere (`SF Pro Display`, `Plus Jakarta Sans`, `Inter`, tight `-0.03em` tracking, `tabular-nums` for clocks and weights). Never use `Instrument Serif`, spindly serif headings, or monospace UI fonts.
- **Status bars:** Real crisp signal, Wi-Fi, and battery icons. Never placeholder `5G` text.
- **Microcopy:** Zero middot chains, zero ellipses, zero colon pills, zero tutorial hint lines, zero dev/study jargon on user screens, zero visible credit counts, zero redundant tab-name headings, zero em dashes, zero en dashes.

## 3. Target architecture (see `docs/09_tech_stack_hld_lld_sdk_spec.md`)

- **Clients (native feel first):**
  - iOS, iPadOS (PencilKit split view), macOS (3-column + Menu Bar quick capture), watchOS: **SwiftUI**
  - Android (M3 Expressive), Wear OS: **Jetpack Compose**
  - Web Workspace PWA: **Next.js**
- **Shared core (~70% logic reuse):**
  - **Rust `polymath-engine`** via UniFFI (Swift/Kotlin) and WASM (Web) for deterministic math: Epley e1RM double progression, 28-day EWMA goal forecasting, `+N days` drift, Adaptive TDEE, IFCT/USDA nutrient aggregation, and Skin Cycling active conflict guards.
  - **Local-first SQLite** with 17 canonical tables (see `docs/09_tech_stack_hld_lld_sdk_spec.md`) + **PowerSync** for cross-device sync.
  - **Design tokens** aligned to `DESIGN.md` and `stitch/screens/`.
- **Native integrations:** 19 Apple SDKs (HealthKit, Screen Time / FamilyControls / ManagedSettings, ActivityKit Live Activities, WeatherKit, Vision OCR, PencilKit, CoreHaptics, EventKit) and 19 Android SDKs (Health Connect, UsageStats/Digital Wellbeing flows without `AccessibilityService`, Live Updates, Weather REST API, ML Kit Text Recognition).
- **Digital twin pipeline:** Everyday Home Twin uses lightweight `< 200 KB` 2.5D Rive (`.riv`) morphable rig at 120 FPS; Sculpt screen loads full CC0 `MPFB2` mesh on demand and frees GPU memory on close (zero paid `SMPL-X`, zero legacy Apple `ODR`).

## 4. Reference assets in this repo

- `review_hub/prototype.html`: Working interactive prototype (`v=21`) covering all pillars, overlays, and 6 device views.
- `stitch/screens/`: All 22 finalized HTML screens with local offline images in `stitch/images/`.
- `stitch/DESIGN.md` and root `DESIGN.md`: Design laws and tokens.
- `docs/01` to `docs/09`: Full product, UX, math, data model, and architecture specs.

## 5. Stage-by-stage build roadmap

- **Stage 1 (Start here on personal Mac):**
  - Verify Xcode + iOS Simulator runtime and install Rust toolchain (`rustup`, `aarch64-apple-ios`, `aarch64-apple-ios-sim`).
  - Scaffold `crates/polymath-engine` with unit-tested deterministic math (habits/streaks, What Now scoring, e1RM double progression, EMA trend weight, `+N days` drift, nutrient totals, Skin Cycling conflict guard).
  - Scaffold `apps/ios` (SwiftUI, iOS 18+) with local SQLite, design tokens matching `DESIGN.md`, and floating liquid-glass `Do / Plan / Fit` capsule.
  - Build and visually verify `Do`, `Plan` (`Day`, `Week`, `Goals`), and `Fit` (`Body`, `Workout`, `Fuel`, `Care`, `Check-in`) side by side against `stitch/screens/` in the iOS Simulator.
- **Stage 2:** Native Apple hooks (HealthKit, FamilyControls/Zen shield, ActivityKit Live Activities, WeatherKit, CoreHaptics, Vision OCR, Ghost Camera Vault with Face ID).
- **Stage 3:** watchOS gym logger + iPad PencilKit split view + macOS workspace & Menu Bar quick capture.
- **Stage 4:** Android Jetpack Compose M3E + Wear OS + Next.js Web Workspace PWA backed by the exact same Rust `polymath-engine` + PowerSync schema.
