# Polymath Build Factory, Phone-Light Delivery & Digital Twin Specification

This document explains how to build 500+ realistic exercise demos and a personal body Digital Twin once in 3D on a Mac, then run them smoothly and cheaply on every phone without draining battery. It also covers the home-screen muscle readiness heatmap and the visual calorie and nutrient balance dashboard.

---

## 1. Phone-First Efficiency Architecture (Build in 3D Offline, Run Light on Phones)

Running a full real-time 3D game engine on every workout screen drains battery, heats up phones, slows startup, and stutters on budget Android devices.

The smarter approach is **build in 3D offline on a computer, deliver ultra-light hardware-decoded assets on phones**:

| Feature | How It Runs on the Phone | Size / Battery / Speed |
| :--- | :--- | :--- |
| **500+ Workout Demos** | Hardware-decoded looping micro-videos (`HEVC .mp4` on Apple, `AV1 .webm` on Android & Web) rendered offline in 2 angles (`45-degree Hero` + `Side Form`) with baked muscle glow | `150 to 350 KB` per clip. Under `2%` CPU via `AVPlayer` / `Media3 ExoPlayer`. Starts in `50ms`. Speed scales `0.5x to 1.5x` for `3-1-1` tempo. Smooth even on a \$150 Android phone. |
| **Home Digital Twin & Muscle Map** | Interactive **2.5D Rive (`.riv`) / vector mesh** driven by user body measurements (`Current` vs `Goal`) and 32 clickable muscle zones | Under `150 KB`. Smooth `120 FPS`. Under `1%` battery. |
| **Optional 360-Degree Spin** | Opened **only on explicit tap**: 16-frame WebP turntable sprite (`~250 KB`, zero 3D GPU), or lazy-loaded `.usdz` / `.glb` AR modal freed immediately on close | Zero idle RAM or GPU cost during normal workout logging. |
| **Zen Breathing & UI Motion** | Native GPU shaders (`Metal` / `AGSL` / `WebGL2`) + Rive `.riv` state machines | Under `50 KB`. Zero server cost. |

---

## 2. Exact Tools & Apps Needed (Mac Inventory + Free Commercial-Safe Stack)

### Already Installed on Your 16-Core Apple Silicon (`arm64`) Mac
- `Xcode` + `xcrun` (iOS, iPadOS, macOS, watchOS, and `USDZ` conversion tools)
- `ffmpeg` (converts raw renders into tiny `HEVC` and `AV1` loops plus poster thumbnails)
- `python3` (parallel job runner, pose angle extractor, and Gemini QA script)
- `node` + `npm` (tooling, optional `@gltf-transform/cli`, and Web companion)

### Free Commercial-Safe Tools to Install When Building Starts
- **Blender 4.2+ LTS** (free native Apple Silicon `.dmg` from `blender.org`): runs headless in parallel (`blender -b --python ...`) with zero UI needed.
- **MPFB2 (MakeHuman 2 extension for Blender):** Uses the **CC0 1.0 Public Domain license**. It is 100% free for commercial apps with full ownership of exported meshes, textures, and body morph targets. We explicitly avoid **SMPL-X** because SMPL-X requires a paid commercial license from Meshcapade / Max Planck.
- **`@gltf-transform/cli`:** Free `npm` CLI to optimize optional on-demand `.glb` assets.
- **Rive Editor (free tier):** Builds the `.riv` Digital Twin heatmap and organic breathing state machines.
- **Open exercise & motion sources:** `free-exercise-db` (800+ public-domain Unlicense records), Mixamo / open mocap clips, Video-to-Mocap (`Plask` / `KinemIQ` / local `MediaPipe` 3D pose extractor), plus offline Google **Veo 3.1** reference renders only when a rare angle has no clean reference.

---

## 3. "1 Golden Proof First, Then Parallel Factory" (5 Stages)

Do not generate 500 exercises blindly. Approve one perfect template first, then run everything in parallel:

1. **Stage 1: Golden Proof (3 test lifts):**
   - Build ONE master `MPFB2` CC0 rigged human `.blend` scene (male & female variants, matte graphite-ceramic athletic shader, studio lighting, 32 muscle-group vertex masks, modular props: dumbbells, barbell, bench, pull-up bar, resistance bands, mat).
   - Render 3 test lifts (`Incline DB Press`, `Back Squat`, `Push-Up`) in both `45-degree` and `Side` angles. Visually inspect and tune lighting, hand grip IK, and muscle glow until approved.
2. **Stage 2: Motion & Prop Mapping:**
   - Map `free-exercise-db` JSON entries to motion clips and equipment rules. Hand inverse kinematics (IK) locks palms cleanly to dumbbells, barbells, handles, or the floor so hands never float.
3. **Stage 3: Parallel Headless Factory (`12` workers):**
   - Run `make build-workouts --workers=12` across the 16-core Mac (or cloud render workers).
   - Each worker runs `blender -b --python render_exercise.py -- <id>`, pipes frames into `ffmpeg` (`150-350 KB` `HEVC` + `AV1` loops + poster PNG), and dumps **Posture AI Form-Rule JSON** (exact min/max joint angles per rep phase straight from the rig bones).
4. **Stage 4: Automated Gemini Vision QA Gate:**
   - Each worker outputs a 4-frame contact sheet PNG. A parallel Gemini Vision script checks every clip for limb clipping, floating props, reversed joints, or bad camera framing before publishing to the CDN manifest.
5. **Stage 5: Batch Shipping:**
   - **Batch 1:** Top 100 gym, home, and travel lifts (`~25 MB` total).
   - **Batch 2:** Next 200 exercises.
   - **Batch 3:** Full 500+ exercise library.

---

## 4. Realistic Custom Digital Twin & Home Muscle Map

### Real Starting Body (Never Always Ripped)
The Digital Twin reflects the user's **actual starting body** (slim, average, softer/higher body fat, curvy, broad, tall, or short). It never forces a shredded 6% body-fat statue.
- **Option A (Private 2-Photo Match):** Local on-device `Vision` / `MediaPipe` extracts silhouette ratios (shoulders, waist, hips, limb thickness, torso depth) with zero cloud upload.
- **Option B (Game-Character-Creator Sculpt):** No photos needed. Drag directly on body regions or slide 6 calm handles (`Height`, `Body Fat`, `Shoulders`, `Waist`, `Upper Muscle`, `Lower Muscle`) in 15 seconds.
- **Grows with real progress:** Progressive overload sets gradually add subtle muscle volume over weeks; sustained Adaptive TDEE calorie deficits slowly soften torso body fat. A timeline scrubber (`Day 1`, `Week 8`, `Today`, `Goal`) replays authentic progress. See Plan 8 for the full Direct Manipulation UX (`Now / Goal / Sculpt` + tap muscles directly on the body to build today's workout).

### Everyday Lightweight Playback
- Everyday Home Twin runs as a `< 200 KB` parametric **2.5D Rive (`.riv`)** rig at `120 FPS` and under `1%` battery.
- The 3D `MPFB2` CC0 Character Creator (`~2.5 MB` mesh with 12 morph targets) opens **only inside the Sculpt modal**, writes 12 floats to `polymath_user.sqlite`, updates the Home Twin, and unloads immediately on close.

### 4B. Dynamic Twin Evolution & Mirror Calibration (Locked Rules)

Your Digital Twin updates automatically from real training and nutrition inside the stateless Rust core (`polymath-engine`), using four locked rules so progress feels honest and never fakes gains:

1. **Exact 12 Shared Normalized Morph Floats (`0.0 to 1.0`):**
   - Both the 3D `MPFB2` Sculpt mesh and the `< 200 KB` 2.5D Rive Home Twin read the exact same 12 values from `body_twin_profile`: `height`, `body_fat`, `shoulders`, `waist`, `hips`, `chest`, `back`, `arms`, `core`, `quads`, `glutes`, and `calves`.
2. **Three Separate Timescales (No Overnight Distortion):**
   - **Short-term readiness (24 to 72 hours):** Updates ONLY the 3-color muscle heatmap (`Coral` recovering, `Emerald` ready, `Slate` under-trained). Never changes body size overnight.
   - **Long-term muscle growth (weeks to months):** Cumulative progressive overload sets hitting `MEV` to `MAV` paired with adequate daily protein nudge the trained muscle's morph float upward at realistic capped monthly rates (`+0.01 to +0.025 / mo` for beginners, slower for advanced). After 4+ consecutive weeks without training a muscle, it gently eases back rather than snapping downward.
   - **Body-fat change (waist & torso):** Driven strictly by your **14-day EMA smoothed scale weight** (an exponential moving average that ignores salty meals and water swings) combined with your weekly **Adaptive TDEE** deficit or surplus.
3. **Monthly Mirror Calibration (Zero Drift):**
   - Formulas alone can drift from reality over 3 to 6 months. Once a month, a calm prompt offers a **Ghost Overlay 2-photo re-match** (or optional waist/chest/arm tape check) that smoothly re-anchors the 12 floats to your real body while preserving your timeline history.
4. **Weekly SQLite History Snapshots (`twin_history`):**
   - One tiny row per week stores `morph_12_json`, `trend_weight_kg`, and `source` (`auto`, `photo`, or `sculpt`) so the `Day 1 -> Week 8 -> Today -> Goal` scrubber replays your real journey offline.

### Active Workout Video Body-Build Tiers (3 Offline Tiers)
- Instead of rendering real-time 3D during workouts (high battery drain), the headless Blender factory renders **3 clean reference build tiers** (`Lean`, `Balanced`, `Broader`, male and female variants) offline.
- Each phone downloads ONLY the single tier matching the user's `body_twin_profile.build_tier` via **Apple Background Assets** or **Android Play Asset Delivery**. Same `150 to 350 KB` clip size and `< 2%` CPU cost, while active demos feel much closer to your own build.

### Home Screen 3-Color Muscle Readiness Heatmap
Displays front and rotatable back silhouettes using 32 clickable muscle groups driven by **Volume Landmarks (`MEV`/`MAV`/`MRV`)** and recovery timers (48 to 72 hours for large muscles, 24 to 48 hours for smaller muscles, adjusted by sleep and HRV):

| Color | Meaning | Example Insight on Home Screen |
| :--- | :--- | :--- |
| **Coral-Ember (`#FF5A36`)** | Freshly trained & recovering | `Upper Chest · 12/14 sets · 62% recovered` |
| **Emerald-Teal (`#10B981`)** | Well-trained & recovered | `Quads & Upper Back · Weekly target hit` |
| **Cool Slate (`#64748B`)** | Under-trained this week | `Rear Delts · 2/10 sets · + Add to next workout` |

---

## 5. Visual Diet Dashboard: Calorie Balance & Nutrient Matrix

### Calorie Balance Diverging Gauge
Shows **Deficit | Maintenance | Surplus** clearly on one horizontal bar against the user's weekly **Adaptive TDEE** (for example: `2,480 kcal` maintenance):
- `-420 kcal deficit · On track for -0.4 kg/wk` (Emerald when matching goal)
- `Maintenance · Energy balanced`
- `+220 kcal lean surplus · Fueling muscle gain`

### Visual Nutrient Completeness Matrix (Consumed vs Missing Today)
Pulls authentic values from **IFCT 2017 (Indian staples)**, **USDA FoodData Central**, and **Open Food Facts** barcode scans. Displays macros (`Protein`, `Carbs`, `Fat`) plus key micronutrients (`Fiber`, `Iron`, `Vitamin B12`, `Vitamin D`, `Calcium`, `Omega-3`, `Potassium`, `Sodium`) with calm 3-state status colors:

- **Emerald (Good):** Daily target reached (for example: `Iron 92%`, `Calcium 88%`).
- **Amber (Low today):** Missing or under target (for example: `Fiber 56%`, `Vit B12 40%`, `Omega-3 Low`).
- **Coral (Watch):** Over daily limit (for example: `Sodium 108%`).

### One-Tap Fix-a-Gap Suggestion
Tapping any Amber nutrient offers one simple local food add-on to close the gap tonight (for example: `Add 1 bowl palak dal + curd -> lifts Fiber & B12 to 92%`).
