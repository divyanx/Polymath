# Polymath Fit, 3D Human Engine, Guided Breathing, and Adaptive Diet Specification

This document covers the full `Polymath Fit` and `Zen` engine upgrade: a proper rigged 3D human model for workouts, Gemini's role in motion and UI animation, per-day location and equipment adaptation, real-time on-device posture coaching, an offline voice buddy, daily photo streaks, non-sci-fi guided breathing and meditation, and a research-backed adaptive diet planner.

---

## 1. Proper Rigged 3D Human Model Engine (Primary Workout Engine)

Earlier we compared static video files against 3D models. For 500+ exercises that adapt to any body, tempo, and location, a **proper rigged 3D human model** is the best primary workout engine.

### Why a 3D Human Model Wins Over Static Videos
- **Tiny offline size:** Render offline from one master `MPFB2` CC0 3D body into `150 to 350 KB` hardware-decoded loops (`HEVC` / `AV1`) across 2 angles (`45-degree` + `Side`). Even 100 core lifts fit in roughly `25 MB` and run at under `2%` CPU offline. Optional lazy-loaded `.glb` / `.usdz` clips stay small (~40 to 120 KB per motion clip) when spinning in 360 degrees.
- **Full 360-degree view:** Users can spin and zoom around the moving body to inspect knee tracking, grip width, or lower-back angle.
- **Live tempo lock:** Playback speed matches the user's exact tempo (`3-1-1`: 3 seconds down, 1 second pause, 1 second up) and stays synced with the Voice Buddy count.
- **Live muscle highlight shader:** Primary working muscles glow softly in Coral-Ember (`#FF5A36`) and helper muscles warm in Amber (`#D97706`) right on the moving mesh as each rep peaks.
- **One skeleton for demos and posture AI:** The exact same 3D joint positions define the target angles used by the live camera Posture Coach. You build form rules once, not twice.
- **Optional AR living-room trainer:** Because Apple uses `.usdz`, iPhone and iPad users can place the 3D trainer on their own floor in one tap to check depth and spacing.

### Base Body & Native Mobile Rendering (No Unity Bloat)
- **Master body rig (commercial-safe CC0):** Built on **MPFB2 (MakeHuman 2 extension for Blender)**, which is **CC0 1.0 Public Domain** (100% free for commercial apps with full ownership of meshes and morph targets; avoids **SMPL-X**, which requires a paid commercial license). Dressed with clean matte studio skin and sportswear shaders plus modular 3D props (dumbbells, barbell, bench, pull-up bar, resistance bands, cable handle, floor mat).
- **Phone-first ultra-light delivery (see Plan 6):** Instead of forcing heavy real-time 3D on every workout screen (which drains battery and heats budget phones), we render offline once in Blender (`12` parallel headless workers on Mac) and ship tiny hardware-decoded looping micro-videos (`150 to 350 KB` `HEVC` on Apple, `AV1` on Android & Web) in 2 angles (`45-degree Hero` + `Side Form`) with baked muscle glow. Home Digital Twin & Muscle Heatmap runs as a `< 150 KB` **2.5D Rive (`.riv`)** vector mesh at 120 FPS.
- **On-demand 360-degree view & AR:** Optional 16-frame WebP turntable sprite or lazy-loaded Apple **RealityKit** (`.usdz`) / Android **Google Filament** (`.glb`) / Web **Three.js** (`.glb`) viewer opens only when explicitly tapped, then frees GPU memory on close.

### Code vs 3D Human Rig vs Video Gen (Clear Role Split)

| Task | Best Engine | Why |
| :--- | :--- | :--- |
| **500+ exercises, muscle maps, tempo, AR** | **Rigged 3D Human Model** (`.glb` + `.usdz`) | Spin 360 degrees, 35 MB offline bundle, locks to tempo, shares skeleton with Posture AI. |
| **Zen breathing, meditation, Do/Plan UI motion** | **Gemini-written Code Shaders + Rive `.riv`** | Calm, organic 60 to 120 FPS motion reacting live to breath, heart rate, and touch. Zero server cost. |
| **Creating new 3D exercise motions offline** | **Video-to-Mocap** (`Plask` / `KinemIQ` / MediaPipe 3D) + optional **Veo 3.1** reference clips | Converts clean trainer clips (or rare-angle Veo 3.1 reference renders) into skeletal joint curves, cleaned in Blender by Gemini Python scripts. |
| **Rare user-invented custom movements** | **Gemini Image Gen** (3-frame form strip) | Fast offline-cached fallback until a 3D motion clip is added to the catalog. |

### How Gemini Powers the Animation Pipeline
1. **Exercise authoring (offline, one-time):** Pair `free-exercise-db` (800+ public-domain exercise definitions with muscles, equipment, and step text) with motion-capture clips converted from clean trainer footage (or Google Veo 3.1 reference clips at ~\$0.05 to \$0.15/sec on Lite/Fast during prototyping). Gemini writes Blender Python cleanup scripts and biomechanical form-rule JSON, then exports `.glb` and `.usdz`.
2. **Code-driven organic animations (app runtime):** Gemini writes deterministic Metal (Apple), AGSL (Android 13+), and WebGL2 (Web) shaders plus Rive `.riv` state machines for organic breathing swells, meditation pacing, habit springs, and canopy light shifts.
3. **Zero live video-gen lag or cost:** Users never wait for an AI server to generate a workout video mid-set.

---

## 2. Per-Day Location & Equipment Adaptation Engine

People do not train in the same room every day. Monday might be at home, Tuesday at a full gym, and Wednesday in a hotel room with zero equipment.

### How It Works
- **Saved Equipment Profiles:** Users save each place once:
  - `Home`: Exact tools checked (for example: dumbbells up to 24 kg, pull-up bar, resistance bands, adjustable bench).
  - `Gym`: Full commercial machines, barbells, cables, and racks.
  - `Travel / Hotel`: Bodyweight only, plus a `Quiet / No jumping` toggle for hotel rooms.
  - `Custom`: Add `Park`, `Office Gym`, or `Friend's Garage`.
- **Weekly Default Map:** Set defaults per day once (for example: `Mon: Home`, `Tue: Gym`, `Wed: Travel`).
- **One-Tap Daily Override:** A small location pill at the top of `Fit` (`Gym · Home · Travel`) lets users switch today's room in one tap, or say it aloud / type it (`"I am traveling today, no equipment"`).

### Movement Equivalence Graph (Smart Instant Swap)
Workouts do **not** hardcode machines. Each day stores abstract **movement slots** (for example: *Upper Chest Push, 4 hard sets, RPE 8*). When the location changes:
- `Tue (Gym)` -> `Incline Dumbbell Press` (3D bench + dumbbell props)
- `Mon (Home)` -> `Floor Dumbbell / Band Press` (3D mat + bands props)
- `Wed (Travel)` -> `Feet-Elevated Slow-Tempo Push-Up` (3D bodyweight + chair/edge prop, `3-1-1` tempo)

The engine preserves weekly muscle **Volume Landmarks** (minimum to optimal hard sets per muscle group per week) and automatically updates reps, tempo, and the 3D human model's props.

---

## 3. On-Device Real-Time Posture & Form Coaching

No cloud video uploads. Everything runs locally on the phone at 30 FPS in full privacy:
- **Apple (iOS / iPadOS / macOS):** Native `Vision` framework (`VNDetectHumanBodyPose3DRequest`), using the Neural Engine and LiDAR when available to read 3D joints in meters.
- **Android & Web:** Google **MediaPipe Pose Landmarker**, tracking 33 3D keypoints on GPU.
- **Anti-jitter 5-step pipeline:**
  1. Capture 30 FPS camera stream locally.
  2. Smooth raw joint jitter with a **One-Euro Filter** (a math filter that stays steady when still and responds fast when moving).
  3. Compute 3D joint angles (hip-knee-ankle depth, elbow flare, spine lean) and compare them straight against the active 3D human exercise rig.
  4. Track rep phases (`standing -> lowering -> bottom -> rising`) with a simple state machine so form checks only trigger at the exact right moment.
  5. Speak one short correction aloud (`"Chest up"`, `"Drop 2 inches deeper"`, `"Slow the lowering"`).

---

## 4. Voice-Guided Workout Buddy ("Turn It On and Just Do It")

Users should not stare at a screen while holding heavy weights:
- **Offline human-like voice:** Run **Kokoro-82M** (quantized `int8` model, roughly 25 to 30 MB) directly on the device using **Sherpa-ONNX** on iOS and Android. Works in basement gyms with zero signal and costs \$0 per spoken cue. Common countdown numbers (`"3, 2, 1, rest"`) are pre-cached in memory for instant timing.
- **Smart music ducking:** Configure Apple `AVAudioSession` (`.playback`, `.duckOthers`) and Android `AudioFocusRequest` (`AUDIOFOCUS_GAIN_TRANSIENT_MAY_DUCK`). Spotify or Apple Music drops softly while the buddy speaks and returns right after.
- **Adaptive coach brain:**
  - Guides sets, `3-1-1` tempo, and rest countdowns with matched haptic taps.
  - Uses **double progression** (bumps weight automatically once you hit the top of your rep range with clean form).
  - Checks daily recovery (sleep, resting heart rate, and HRV, which stands for heart rate variability, a measure of nervous system readiness) and offers a lighter day or mobility flow when tired (*Gentler Streak* pattern).
  - Supports quick voice/tap swaps (`"Shoulder feels tight, give me a safer chest move"`).
  - One simple audio switch: `Full Voice`, `Timers Only`, or `Muted`.

---

## 5. Daily Photo Streak (Visual Body Check-In)

Daily scale weight bounces up and down from water and salt. Consistent visual check-ins show real change:
- **Ghost Overlay camera:** Draws a faint translucent outline of the user's baseline photo inside the viewfinder, with shoulder and foot guides so distance and angle match every day.
- **Private vault:** Locked behind Face ID or Android Biometric, stored on-device first with optional end-to-end encrypted sync.
- **Visual streak & timelapse:** Ties straight into the `Fit` habit streak, adds a smooth Day 1 vs Day N drag slider, and exports a 30-day or 90-day timelapse video in one tap.

---

## 6. Research-Backed Training Plans for Every Body & Goal

- **Honest science on body types:** Classic labels (*ectomorph, mesomorph, endomorph*) are helpful casual terms, not fixed biology. Real programming uses **current body composition** (lean body mass, estimated body fat %, height, age), training experience, weekly schedule, injury limits, and recovery signals. Onboarding stays short and friendly while the math uses real metrics.
- **Volume Landmarks:** Programs scale sets per muscle group between **MEV** (Minimum Effective Volume, the fewest sets that spark growth) and **MAV** (Maximum Adaptive Volume, the sweet spot, usually 10 to 20 hard sets per muscle per week), pulling back before **MRV** (Maximum Recoverable Volume) to prevent burnout.
- **800+ movements ready:** Seeded from `free-exercise-db` (public domain Unlicense) and mapped to equipment profiles so every goal (fat loss, muscle gain, strength, runner support, desk posture) works at home, gym, or while traveling.

---

## 7. Non-Sci-Fi Guided Breathing, Meditation & NSDR

The previous glowing concentric teal ring looked too sci-fi, like a radar screen. We replaced it with **calm, organic, tactile visuals** inspired by *Apple Mindfulness*, *How We Feel*, and quiet ink-water stillness.

### Visual Direction (Zero Sci-Fi HUDs)
- Deep calm dusk-slate backdrop (`#0E131B`) with generous quiet space.
- Soft matte frosted mineral pebble / organic water-swell shape in muted sage-teal (`#1B3B3A`, `#7FB3A8`) and soft pearl light (`#E6F4F1`).
- Smooth GPU-driven easing that physically mirrors breathing volume (no laser circles, no glowing grid lines, no neon cyan).

### Evidence-Based Protocols
- **Cyclic Sighing (Physiological Sigh):** Two quick nose inhales (fill about 70%, then a short top-off inhale), followed by one long slow mouth exhale. In Stanford's 2023 *Cell Reports Medicine* trial (Balban et al.), 5 minutes a day beat both box breathing and standard meditation for improving mood and lowering stress. Paired with a gentle double-tick haptic on the inhale top-off and a long fading vibration on the exhale.
- **Box Breathing (`4-4-4-4`):** Steady reset before deep work or heavy lifts.
- **HRV Resonance (`5.5` breaths/min):** Slow paced breathing that maximizes heart rate variability recovery.
- **4-7-8 Wind-Down:** Evening calm-down before sleep.
- **Voice-Guided Meditation & NSDR (Non-Sleep Deep Rest / Yoga Nidra):** 10 to 20 minute guided body scans that restore afternoon focus and log directly to Mindful Minutes.

---

## 8. Research-Backed Adaptive Diet & Nutrition Engine

Static calorie formulas go stale within weeks because human metabolism adapts as weight changes. Polymath uses a **closed-loop nutrition engine**:

### Calorie & Macro Math
- **Starting estimate:** **Mifflin-St Jeor** when body fat % is unknown, or **Katch-McArdle** when lean body mass is known (more accurate for muscular or higher-body-fat bodies).
- **Adaptive TDEE (*MacroFactor*-style):** Every week, the engine compares your logged daily calories against your smoothed trend weight. It recalculates your real daily energy burn automatically instead of trusting rough smartwatch calorie guesses.
- **ISSN Sports Nutrition macros:**
  - **Protein:** `1.6 to 2.2 g/kg` of body weight (`2.2 to 2.6 g/kg` of lean body mass while losing fat so muscle stays protected).
  - **Healthy fats:** Minimum floor of `0.7 g/kg` to support hormones.
  - **Carbs:** Remaining calories, scaled slightly higher on heavy `Fit` training days.

### Hybrid Food & Micronutrient Database (Indian + Global)
- **IFCT 2017 (ICMR-NIN):** Lab-tested values for 151+ nutrients across authentic Indian raw staples (dal, roti, paneer, ragi, millets, vegetables) so Iron, Calcium, Fiber, B-vitamins, and Zinc are accurate.
- **USDA FoodData Central (FDC):** Free official API for global whole foods and full micronutrient profiles.
- **Open Food Facts:** Free crowdsourced barcode scanner for packaged Indian and global retail foods.
- **Cooking retention factors:** Adjusts raw-to-cooked weight and heat-sensitive vitamin loss (like Vitamin C and B vitamins).

### Fast Daily UX
- Barcode scan, voice log, or quick meal photo log.
- Cuisine-aware daily meal plans (Indian vegetarian, high-protein non-veg, quick desk lunches) matched to exact daily calories and macros.
- One-tap grocery list sent straight to `Polymath Do`.

---

## 9. Two-Way Apple HealthKit & Android Health Connect Sync

| Metric | Apple HealthKit & Watch | Android Health Connect & Wear OS |
| :--- | :--- | :--- |
| **Live Workout** | `HKWorkoutSession` + `HKLiveWorkoutBuilder` (closes Move/Exercise rings) | Wear OS `ExerciseClient` -> Health Connect `ExerciseSessionRecord` + `HeartRateRecord` + `ActiveCaloriesBurnedRecord` |
| **Breathing & Meditation** | `HKCategoryTypeIdentifier.mindfulSession` | `MindfulnessSessionRecord` (breathing, meditation, unguided) |
| **Meals & Hydration** | `HKCorrelationTypeIdentifier.food` + water | `NutritionRecord` (macros + micros) + `HydrationRecord` |
| **Recovery Inputs (Read)** | Sleep, HRV, Resting HR, Weight, Body Fat % | `SleepSessionRecord`, `HeartRateVariabilityRmssdRecord`, `WeightRecord`, `BodyFatRecord` |

---

## 10. Clean Layout & 3-Phase Build Roadmap

### Keeping Polymath Simple (No Feature Clutter)
- **`Polymath Do` stays paper-clean:** Only Habits, top 3 Focus tasks, and folded low-priority rows.
- **`Polymath Fit` has 4 calm sub-tabs (bottom bar stays strictly 3 tabs: `Do`, `Plan`, `Fit`):**
  - `Body` (Location pill + realistic Body Twin + Time-Scrub Horizon Dial + Voice Buddy + Posture Coach button)
  - `Fuel` (Adaptive TDEE + macros + micronutrients + daily meal plan + grocery export)
  - `Care` (Optional toggle in Settings: AM/PM skincare, 4-Night Skin Cycling, conflict guard, live weather cues, and weekly Hair & Scalp rhythm)
  - `Check-in` (Daily Ghost Overlay photo streak for body, skin, and hairline + trend weight + Health sync)
- **`Zen` has 2 simple sub-tabs:** `Shield` (app blocking) and `Breathe & Rest` (organic breathing + NSDR / meditation).

### 3-Phase Delivery Plan
1. **Phase 1 (Core Launch):** `Do`, `Plan`, `Zen` (`Shield` + organic non-sci-fi Cyclic Sighing, Box, NSDR with voice and haptics), and `Fit` core (master rigged 3D human model + first 100 exercises, Home/Gym/Travel location swap, Kokoro voice buddy with music ducking, Daily Photo Streak, two-way Apple HealthKit + Android Health Connect).
2. **Phase 2 (Smart Fuel, Care & Posture AI):** Adaptive TDEE + ISSN diet engine (`IFCT 2017` + `USDA` + `Open Food Facts` + meal planner + grocery export to `Do`), `Polymath Care` (AM/PM routines, 4-Night Skin Cycling, active conflict guard, WeatherKit/Weather API cues, Hair & Scalp timer), and on-device Camera Posture Coach (top 30 compound lifts).
3. **Phase 3 (Full 500+ Library & AR):** Expand to 500+ retargeted 3D motion clips, full-library CV posture rules, and Apple `USDZ` AR living-room trainer.

---

## 11. Polymath Care: Science-Backed Skincare & Hair Care

`Care` lives cleanly as an optional 4th sub-tab inside `Fit` (`Body`, `Fuel`, `Care`, `Check-in`, hideable anytime in Settings) so the bottom navigation never bloats. It can also anchor a single quiet morning or evening habit line on `Do`.

### A. Minimalist AM/PM Skincare & 4-Night Skin Cycling
- Pure paper hairline lists capped at 3 to 4 practical steps per routine (`Morning Care` and `Evening Care`), never overwhelming 10-step walls.
- **Automated 4-Night Skin Cycling:**
  - **Night 1 (Exfoliation):** Gentle chemical exfoliant (`AHA` or `BHA`).
  - **Night 2 (Retinoid):** `Retinol` or `Adapalene` pea-sized application on dry skin.
  - **Nights 3 & 4 (Barrier Recovery):** Ceramides, hyaluronic acid, and niacinamide with zero harsh actives.

### B. Active Ingredient Conflict Guard (`polymath-engine`)
Runs purely deterministically on device inside Rust `polymath-engine` to warn or automatically shift conflicting actives in the same routine:
- **Blocks / shifts same-routine stacking of:** `Retinol + AHA/BHA` (barrier irritation), `Retinol + Benzoyl Peroxide` (deactivates retinoid), `Vitamin C (L-Ascorbic) + Retinol` (pH clash; splits Vit C to AM and Retinol to PM), and `AHA/BHA + Benzoyl Peroxide` (over-drying).
- **Safe buffers allowed AM or PM:** `Niacinamide`, `Ceramides`, and `Panthenol`.

### C. Live Weather, UV, Humidity & AQI Context
- Connects to native Apple **`WeatherKit`** (`WeatherService.shared.weather(for:)`) and Android/Web Weather REST API (`UV Index`, `Humidity`, `AQI`).
- Adapts one calm daily context card automatically: high `UV` highlights `SPF 50` plus a midday reapply cue; dry air / low humidity nudges a richer barrier cream; high `AQI` nudges an evening double-cleanse.

### D. Weekly Hair & Scalp Cycle
- Follows a realistic weekly rhythm instead of a fake daily wash checklist: wash-day cadence every 2 to 3 days, plus `2x/week` active scalp wash (`Ketoconazole`, `Zinc Pyrithione`, or `Salicylic`).
- **Built-in 3-minute leave-on timer:** Tapping the timer pill starts a live countdown with a soft water-ripple pulse and gentle chime when ready to rinse.
- Adapts pre-wash oiling to scalp type (automatically skips heavy oiling prompts for oily or flaky scalps).
- Includes an optional reminder slot for dermatologist-prescribed topicals. Polymath is strictly a personal habit tracker; it never diagnoses skin or hair conditions and never prescribes treatment.

### E. Cross-Pillar Ties & Private Bottle Scanner
- **Sweaty `Fit` workout tie:** Heavy training days gently nudge a post-workout scalp rinse or shift wash day forward.
- **`Fuel` nutrient links:** Persistent gaps in `Protein`, `Iron`, `Zinc`, `Omega-3`, or `B12` link quietly to skin barrier and hair support.
- **Ghost Overlay `Check-in`:** Adds optional monthly biometric-locked **Skin** and **Hairline / Crown** progress photos alongside body check-ins inside the encrypted local vault.
- **On-device Bottle Scanner:** Offline `Vision` / `ML Kit` text recognition reads INCI ingredient labels to detect active classes and tracks PAO (`6M` / `12M`) open-jar expiry dates.

---

## 12. Reality-Based Strength Tracking, Muscle-Wise Progress & Goal-Date Drift (`+N days`)

### A. Expected vs Actual (`Epley e1RM` + RIR Double Progression)
- Computes estimated 1-Rep Max cleanly inside Rust `polymath-engine`: `e1RM = weight * (1 + reps / 30)` for `1 to 12` reps, paired with optional RIR (reps in reserve).
- **Dynamic live recalibration:**
  - Beating expected load/reps across working sets steps next session up (`+2.5% to +5%` upper body, `+5%` lower body, e.g., `26 kg x 8 -> 28 kg x 8`).
  - Falling short due to fatigue, poor sleep, or low HRV recalibrates remaining sets (`Set 4` adjusts down to `24 kg x 8`) and holds next session's target realistically so progression follows real capacity, never rigid wishful math.

### B. Muscle-Wise Progress Across Days & Weeks
- Tracks weekly completed working sets vs `MEV / MAV / MRV` and rolling 4-week `e1RM` percentage change per muscle group (`Chest`, `Shoulders`, `Back`, `Quads`, `Arms`).
- Drives both the 4-state `Your Body` muscle readiness map (`Coral` Today, `Emerald` Fresh, `Slate` Resting, `Amber` Due / getting missed) and the interactive **Muscle-Wise Progress Sheet** (`This Week` / `4 Weeks`) showing micro-arcs, sparklines, and 1-tap `+ Add to today` for lagging groups.

### C. Reliable Goal-Date Forecast & Constructive `+N days` Drift
- Uses a **28-day Exponentially Weighted Moving Average (`EWMA`)** across both smoothed trend weight / Adaptive TDEE adherence and rolling `e1RM` velocity, adding a realistic diminishing-returns curve near the goal and a confidence label (`Learning` in weeks 1 to 2, `Steady` in weeks 3 to 6, `High` after week 6).
- **Constructive Missing-Day Drift (`+N days`):** Calculates exact marginal calendar-day delay when a session or daily target is skipped (for example, skipping 1 lift at `4/wk` shifts the Goal date out `+2 days`), paired immediately with a Never Miss Twice recovery cue (`"Recover today (-2d)"`) that pulls the horizon right back once completed.
