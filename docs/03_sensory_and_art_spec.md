# Polymath v2 Visual, Motion, Sound, and Haptics Specification

This document locks the **"Sculptural Daylight & Prism"** art direction, all 10 bespoke studio renders, and the full sensory system for Polymath across iPhone, Android, iPad, Mac, Watch, and Web.

---

## 1. What Was Removed (and Why)

Earlier drafts looked dated and artificial because of four choices. All four are permanently retired:

- **Warm beige and putty backgrounds** (`#F7F6F2`, `#EFECE6`, pale peach `#F8CEA0`) replaced with crisp pure white (`#FFFFFF`) and cool alabaster mist (`#F5F7FA`).
- **Crude 2D inline SVG drawings** (flat sun circle, stick-figure bench press, bathroom-sign muscle silhouettes) replaced with 10 bespoke studio renders.
- **Neon green** (`#2EE585`) inside `Fit` replaced with **Athletic Coral-Ember** (`#FF5A36`) over deep obsidian (`#0B0D12`).
- **Silent flat checkboxes** replaced with micro-varied sound clips, spring physics, and platform-native haptics.

---

## 2. Finalized Studio Art Kit (10 of 10 Verified)

### Brand Mark and Self-Explanatory Suite App Icons (Updated)
![Polymath Do, Plan, and Fit self-explanatory app icons](/Users/divyansh/.gemini/antigravity/brain/b761326f-89e0-44b6-85c0-cdbd399d7a82/art/art_brand_icons_v3.jpg)

All three icons share one sculpted open-ring family with a distinct, immediately clear symbol inside each ring:
- `Polymath Do` (Cobalt Glass `#2563EB`): sculpted **checkmark** (also the default unified single-app icon).
- `Polymath Plan` (Midnight Slate & Amber `#D97706`): staggered **schedule bars** over a horizon line (module + alternate app icon).
- `Polymath Fit` (Obsidian & Coral-Ember `#FF5A36`): angled **machined dumbbell** (module + alternate app icon).

### Four Living Momentum Canopies
![01 Clear Dawn canopy](/Users/divyansh/.gemini/antigravity/brain/b761326f-89e0-44b6-85c0-cdbd399d7a82/art/art_canopy_dawn.jpg)

![02 Building Rhythm canopy](/Users/divyansh/.gemini/antigravity/brain/b761326f-89e0-44b6-85c0-cdbd399d7a82/art/art_canopy_rhythm.jpg)

![03 Peak Flow canopy](/Users/divyansh/.gemini/antigravity/brain/b761326f-89e0-44b6-85c0-cdbd399d7a82/art/art_canopy_flow.jpg)

![04 Evening Stillness canopy](/Users/divyansh/.gemini/antigravity/brain/b761326f-89e0-44b6-85c0-cdbd399d7a82/art/art_canopy_reset.jpg)

### `Polymath Fit` Dark Studio 3D Ceramic Set
![Incline DB Press 3D render](/Users/divyansh/.gemini/antigravity/brain/b761326f-89e0-44b6-85c0-cdbd399d7a82/art/art_fit_press.jpg)

![Cable Chest Fly 3D render](/Users/divyansh/.gemini/antigravity/brain/b761326f-89e0-44b6-85c0-cdbd399d7a82/art/art_fit_fly.jpg)

![Overhead Rope Tricep Extension 3D render](/Users/divyansh/.gemini/antigravity/brain/b761326f-89e0-44b6-85c0-cdbd399d7a82/art/art_fit_tricep.jpg)

![Upper-body muscle load anatomy map](/Users/divyansh/.gemini/antigravity/brain/b761326f-89e0-44b6-85c0-cdbd399d7a82/art/art_fit_anatomy.jpg)

### `Zen Mode` and Organic Breathing Visual (Updated: Non-Sci-Fi)
![Organic frosted mineral pebble breath swell on dusk slate](/Users/divyansh/.gemini/antigravity/brain/b761326f-89e0-44b6-85c0-cdbd399d7a82/art/art_zen_breathing.jpg)

Replaced the earlier concentric glowing teal ring because it looked too sci-fi. The new visual uses a soft matte mineral pebble and gentle sage-teal mist on calm dusk slate (`#0E131B`), matching *Apple Mindfulness* and *How We Feel*. See `polymath_fit_nutrition_mind_spec.md` (Plan 5) for the full **3D Human Workout Engine**, **Gemini motion pipeline**, **Cyclic Sighing breathing protocols**, and **Adaptive Diet Engine**.

---

## 3. Core Palette Tokens

| Surface / Module | Primary Token | Purpose |
| :--- | :--- | :--- |
| **Light App Sheet (`Do`, `Plan`)** | `#FFFFFF` / `#F5F7FA` | Clean paper-like clarity with `#0D1117` primary ink. |
| **Dark Studio (`Fit`, `Watch`, `Zen`)** | `#0B0D12` / `#141821` | Calm low-glare gym and deep focus surface (`#F4F6FA` ink). |
| **`Polymath Do`** | Cobalt Glass `#2563EB` | Daily anchors, focus actions, and duration ruler accent. |
| **`Polymath Plan`** | Horizon Amber `#D97706` | Energy curves, schedule blocks, and calendar sync. |
| **`Polymath Fit`** | Coral-Ember `#FF5A36` | Active set logging, muscle heat, heart rate, and rest timers. |
| **`Zen` Focus & Recovery** | Emerald-Teal `#10B981` / `#0D9488` | Healthy momentum flow, calm breath waves, and mindful shielding. |

---

## 4. Motion, Sound, and Haptics Stack

### Animation & Shader Engine
- **Canopy option A (Studio Art + Shimmer):** The 4 bespoke frosted-glass alpine/waterscape renders with gentle parallax breathing and subtle GPU light drift.
- **Canopy option B (Live Shader):** Native GPU shader (SwiftUI `MeshGradient` + Metal on Apple, Compose `RuntimeShader` AGSL on Android 13+, WebGL2 GLSL on Web) with fine film grain and expanding momentum waves on habit checks.
- **Rive (`.riv`) state machines:** One shared binary format across `rive-ios`, `rive-android`, and `rive-react` (3x to 5x smaller than Lottie JSON) for habit check morphs, organic Zen breathing swells, and rest-end ripples.
- **Proper 3D Human Model (`Fit`, Offline-to-Mobile-Light):** One master **CC0 `MPFB2` (MakeHuman 2)** rigged human body with modular props rendered offline in headless Blender into tiny hardware-decoded `HEVC`/`AV1` micro-loops (`150-350 KB`), paired with a `< 150 KB` **2.5D Rive (`.riv`) Digital Twin** heatmap on the home screen. Optional lazy-loaded `RealityKit` (`.usdz`) / `Google Filament` (`.glb`) / `Three.js` (`.glb`) viewer opens only on explicit tap. See Plans 5 and 6.
- **Shared springs:** Tap `0.28s / 0.78` damping; Sheet snap `0.42s / 0.72` damping (aligned with SwiftUI `.spring` and Android `MotionScheme.expressive()`). Reduced Motion falls back to `180ms` opacity fades.
- **Cross-pillar switching transitions:** Elastic nav capsule morph, `320ms` daylight-to-obsidian radial eclipse (`Do` / `Plan` to `Fit`), `480ms` Zen pebble bloom, shared-element hero continuity, and subtle switch cues are locked in `polymath_direct_manipulation_ux_spec.md` (**Plan 8, Section 5**).

### Micro-Varied Sound Bank (Under `1.2 MB` Total)
Inspired by *(Not Boring) Software* and *Things 3*, every repeated action ships **8 subtle pitch/filter variations** (`.caf` on Apple, `.ogg` on Android, `.webm` on Web). Respects Silent switches and Focus modes, with one toggle (`Off / Subtle / Expressive`).

| Action | Sound Character | Details |
| :--- | :--- | :--- |
| **Errand check** | Dry graphite / paper snap | Crisp `45ms` tap with `+/- 3%` pitch shift. |
| **Habit check** | Warm marimba / glass bell | Ascending pentatonic sequence (`C5 -> E5 -> G5`). |
| **All habits complete** | Radiant `Peak Flow` chord | Soft `C Maj9` shimmer unlocking Flow canopy. |
| **Duration ruler / Lens tick** | Watch-crown detent | Mechanical tick on every 5-minute notch. |
| **`Fit` set logged** | Bumper-plate thump + bell | Low punch (`135Hz -> 52Hz`) plus clean confirm tone. |
| **Rest timer finished** | Triple ceramic chime | Gentle ascending ping audible over gym music. |
| **Goal milestone reached** | Confident twin chord | Clean two-note confirmation (`D5 -> A5`). |
| **Zen Mindful Shield** | Calm breath tone | Slow rising `220Hz -> 262Hz` tone + optional rain soundscape. |

### Haptic Choreography Matrix

| Action | Apple `CoreHaptics` (`.ahap` / Taptic) | Android `VibrationEffect.Composition` | Mac Trackpad |
| :--- | :--- | :--- | :--- |
| **Errand check** | Light impact (`0.35`, sharpness `0.6`) | `PRIMITIVE_TICK` (`0.4`) | Subtle click |
| **Habit check** | Crisp double-tap (`0.7` -> `0.45`) | `PRIMITIVE_CLICK` (`0.8`) | Firm detent |
| **Peak Flow unlocked** | Soft swell + harmonic tap | `PRIMITIVE_THUD` + `PRIMITIVE_TICK` | Dual pulse |
| **Ruler tick (5m)** | Rigid detent (`0.45`, sharpness `0.9`) | `PRIMITIVE_LOW_TICK` (`0.5`) | Alignment detent |
| **`Fit` set logged** | Heavy bumper thump (`0.95`) | `PRIMITIVE_THUD` (`0.95`) | N/A |
| **Watch rest end** | 3 silent crisp wrist taps (`0.85`) | Wear OS triple wrist pulse | N/A |
| **Zen breathing ring** | Soft rising wave (eyes-closed pace) | `PRIMITIVE_SLOW_RISE` | N/A |

---

## 5. Psychology-to-Sensory Loop

| Principle | Plain-English Meaning | Visual, Sound, Motion & Haptic Wiring |
| :--- | :--- | :--- |
| **UbiFit Garden** (Consolvo, CHI 2008) | Ambient reflection beats nagging charts. | Canopy art transitions from Dawn to Rhythm to Flow as anchors finish. |
| **Never Miss Twice** (Lally, 2009) | Missing 1 day does not break a habit; shame triggers quitting. | Stillness switches to calm twilight waterscape with zero angry red streaks. |
| **Choice Overload** (Iyengar & Lepper, 2000) | Too many options freeze action. | Focus 3 cap + folded low-priority row + tactile `"What now?"` ruler. |
| **Implementation Intentions** (Gollwitzer, 1999) | `If-Then` trigger cues double follow-through. | Quiet 1-line cue under Focus tasks (`After 10:15 sync`). |
| **Progress Principle** (Amabile, 2011) | Small visible wins drive daily motivation. | Ascending marimba chime + spring burst ring + canopy bloom. |
| **Peak-End Rule** (Kahneman, 1993) | People judge a day by its peak and ending. | `C Maj9` Peak Flow chord + calm Curated Digest when Zen finishes. |
| **Mindful Friction** (Heidelberg / Max Planck, *PNAS*) | A short pause cuts distracting opens by 57%. | 5-second organic matte breath swell + calm breath tone on Shield. |
