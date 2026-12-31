# Polymath Plan 9: Master Feature Inventory, Visual Grammar & Interaction Map

This document is the single complete blueprint for Polymath v2 before Stage 1 code starts inside `/Users/divyansh/Personal/polymath`.
It lists:
1. Every feature discussed across `Do`, `Plan`, `Fit` (`Body`, `Workout`, `Fuel`, `Care`, `Check-in`), `Zen`, and all 6 devices.
2. Intuitive **at-a-glance visual elements** and newly discovered zero-bloat UX innovations.
3. The exact screen-by-screen, sheet-by-sheet, and cross-device interaction map.

Zero em dashes, zero en dashes. All user-facing copy follows strict plain English and zero-slop rules.

---

## 1. Complete Master Feature Inventory

### A. `Polymath Do` (Pure Paper Daily Anchor)
- **Living Momentum Canopy:** 4 real-time daylight states (`Clear Dawn`, `Building Rhythm`, `Peak Flow`, `Evening Stillness`) paired with **Today's Momentum Ring** reflecting live completion of Habits + Focus anchors.
- **Habits with 7-Day Rhythm Beads:** Daily and weekly-cadence habits (`Morning 5K run`, `Strength training`, `Piano practice`) with **7 compact rhythm beads** right beside each streak (`14d`, `3/wk`, `9d`) plus a gentle warm Amber **Never Miss Twice** halo on today's bead when a streak needs care.
- **Focus 3 Curtain:** Maximum 3 active high-impact tasks on pure white paper. Quietly folds lower-priority errands below, showing a calm warm Amber `"1 drifting"` cue whenever a stale task sits untouched.
- **5 Priority Lenses (Hidden Until Tapped):** `Smart` (`0 to 100` score), `Eisenhower`, `ICE`, `Frog`, and `Quick` under a minimal `Sort` link so the calm surface never looks like a spreadsheet.
- **`What now?` Decision Sheet:** Smooth tactile duration ruler (`10 to 90 min`) + energy mode (`Hardest first`, `Quick win`, `Goal impact`, `Low energy`) + **live finish window** (`Fits 9:41 to 10:11`) + optional `Zen` block switch.
- **Two-Way Calendar & Health Auto-Check:** Reads Apple Health / Health Connect workouts and writes finished anchors automatically.

### B. `Polymath Plan` (`Today`, `This Week`, `Horizons`)
- **`Today` (Energy-Matched Timeboxing):** Interactive warm-Amber Daylight Energy Arc (`8 AM` to `8 PM`) with a gently breathing golden peak bead, suite-connected vertical hairlines (`Cobalt` Do, `Amber` Plan, `Coral` Fit, `Sage` Zen), and inviting open-slot gaps where 1 tap reserves Apple / Google Calendar.
- **`This Week` (Horizon Rhythm Ribbon):** Replaces flat vertical bar charts with a sculptural 7-day weighted load ribbon (`Mon` to `Sun`) with daily pace beads, tapping any day shows its anchors, and heavy days offer 1-tap `Move to Fri` rebalancing.
- **`Horizons` (Long-Term Goals):** Capped at 3 active goals (`Ship indie game vertical slice`, `Staff AI engineer promotion`). Interactive **4-Milestone Stepping-Stone track**, calm pace whisper (`On pace` / `Needs a slot`), 1-tap `Slot 11:00` action, linked habit note, and a whisper-quiet `Shape next week` sparkle link (zero visible credit counts).

### C. `Polymath Fit` (Unified `#0B0D12` Obsidian Studio)
All 5 `Fit` experiences share one seamless `#0B0D12` Obsidian Studio canvas, `#141821` elevated surfaces, `#F4F6FA` ink, and dark floating bottom capsule so switching inside `Fit` never feels like changing apps. Clean 2-row header (`Body`, `Fuel`, `Care`, `Check-in`) prevents clipping on `393px` screens.

- **`Your Body` (Digital Twin + 4-State Readiness + Time-Scrub Horizon Dial):**
  - Realistic non-ripped starting body (private 2-photo on-device match OR interactive Game-Character-Creator **Body Sculpt Drawer** with live `Body fat`, `Shoulders`, and `Muscle` sliders).
  - **4-state muscle map directly on the body:** `Coral pulse` = Today's target, `Emerald` = Fresh & recovered, `Muted slate` = Resting, `Warm Amber` = Due / getting missed this week.
  - Compact glance bar (`Chest & Shoulders today` + `Progress` + `Sculpt`).
  - **Interactive Muscle-Wise Progress Sheet (`This Week` / `4 Weeks`):** Precision micro-arcs, 4-week strength sparklines, plain-English trend per muscle (`+6% strength`, `Resting`, `Fresh`, `Missed 6d, due this week`), and 1-tap `+ Add to today`.
  - **Tactile Time-Scrub Horizon Dial (`Day 1 -> Today -> +3 mo -> +6 mo -> Goal`):** Scrubs smoothly backward to baseline or forward to projected physique with future rim-light aura and live weight/date whisper.
  - **Constructive `+N days` Missed-Day Drift:** Toggling `"Miss 1 day?"` visibly shifts Goal date out `+2 days` (`Jul 18` to `Jul 20, 2027`) in warm Amber; `"Recover today (-2d)"` pulls it right back.
  - **Smart Location Equipment Swap (`Gym`, `Home`, `Travel`):** Swaps the entire exercise list, equipment tags, and target loads cleanly on the fly.
- **`Active Workout` & `Exercise Detail`:**
  - Always returns to `Your Body` (`< Your Body`), never across pillars to `Do`.
  - Swipe left/right across the studio athlete figure to switch moves; drag to inspect Side form angle; 2 quiet top-right icons (Voice Buddy & Posture Check).
  - **Live Posture Coach Overlay:** Translucent joint alignment guide over the figure (`Elbows 45 deg, balanced depth`) powered offline by `Vision 3D` / `MediaPipe`.
  - **Offline Voice Buddy:** `Kokoro-82M int8` + `Sherpa-ONNX` with music ducking.
  - **Reality-Based Strength Tracking (`Epley e1RM` + RIR Double Progression):** Shows expected weight/reps vs actual, inline `- / +` rep steppers, and live recalibration (beating target queues next week up to `28 kg x 8`; falling short auto-adjusts Set 4 down to `24 kg x 8` to keep form sharp).
  - **Exercise Detail Sheet:** Target muscles, concise form cues, warm-up ramp, 4-week `e1RM` trajectory (`30 -> 31.5 -> 33 kg`), and 1-tap `Swap move`.
- **`Fuel` (Sculpted Equilibrium Arc + Live Meal Logging):**
  - **Sculpted Equilibrium Arc Hero:** `220deg` dark precision gauge with subtle ticks, breathing emerald tip, centered kcal left (`560`), and live balance (`420 deficit`).
  - **3 Frosted Liquid-Glass Macro Vessels (`Protein`, `Carbs`, `Fat`):** Rising fluid gradients with meniscus highlight, bold logged grams, and quiet remaining grams.
  - **5 Living Micronutrient Orbs (`Fiber`, `Iron`, `B12`, `Zinc`, `Omega-3`):** Circular mineral rings; healthy stay calm emerald; low gently pulse warm Amber to invite tap naturally (zero tutorial text), unfolding a 1-tap contextual dinner fix.
  - **Complete Interactive Meal Logger Sheet:** `Breakfast / Lunch / Dinner / Snack` slots, natural-language meal parser (`"2 roti, palak dal, curd"`), `Search / Plate / Barcode` camera previews, and local Indian (`IFCT 2017`) + global (`USDA`) catalog. Every log or removal recalculates calories, Equilibrium Arc, macro vessels, and micronutrient orbs live.
- **`Care` (Optional Science-Backed Skincare & Hair Care):**
  - Hideable toggle in Settings; bottom bar stays strictly 3 tabs (`Do`, `Plan`, `Fit`).
  - Dark `#0B0D12` studio with soft breathing `AM` warm amber / `PM` sage-teal wash + clean `AM / PM` switch.
  - Minimalist 3 to 4 step routines, automated **4-Night Skin Cycling** (Exfoliate -> Retinoid -> 2x Barrier Recovery), deterministic **Active Ingredient Conflict Guard** in Rust, live **WeatherKit / Weather REST API** cues (`UV`, `Humidity`, `AQI`).
  - Weekly **Hair & Scalp Cycle** (`Wash day / Rest day` toggle + `2x/wk` active scalp wash with live **3-minute leave-on water-ripple countdown timer**).
  - **Interactive Bottle Shelf & INCI Scanner Sheet:** Tracks active classes, `PAO` (`6M / 12M`) open-jar expiry, offline label scan preview, and live conflict check (`"Test BHA tonight"` warning). Strictly a personal tracker, never medical diagnosis.
  - Cross-pillar ties: sweaty `Fit` workouts trigger post-workout rinse; `Fuel` nutrient gaps link quietly to skin barrier and hair support.
- **`Check-in` (14-Day Trend Weight Curve + Interactive Ghost Compare):**
  - **14-Day Smoothed Trend Weight Curve:** Noisy daily dots + glowing emerald EMA curve + inline `-0.1 / +0.1 kg` weight logger recalculating curve and weekly delta live.
  - **Interactive Ghost Overlay Vault (`Body`, `Skin`, `Hairline`):** Working **Before/After drag-compare slider** (`Day 1` vs `Today`), biometric-locked `Private vault` badge, `14d streak` ribbon, and full **Ghost Overlay Camera Modal** with translucent silhouette frame and live shutter check-in.

### D. `Zen` (Focus Shield & Organic Calm)
- Living sage-teal top aura on the `Zen` setup sheet + pulsing pebble dot.
- **Contextual Living Cards:** `Mindful pause` (concentric sage breath ripple, live app/alert summary) and `Deep lock` (matte obsidian seal with live calculated end time, `"Sealed until 10:06"` updating with `25 / 45 / 60 min`).
- Native app shielding (`FamilyControls` on Apple, Play-compliant `UsageStatsManager` on Android with zero `AccessibilityService`), curated VIP-safe alert digest, and non-sci-fi matte mineral pebble breathing (`Cyclic Sighing`, `Box`, `Sleep`, `NSDR`).

---

## 2. Intuitive At-a-Glance Visual Grammar & Newly Discovered UX Innovations

| Visual Element / Innovation | Where It Lives | What It Answers in 1 Second |
| :--- | :--- | :--- |
| **Today Momentum Ring** | `Do` canopy header | How today is going overall (Habits + Focus progress). |
| **7-Day Habit Rhythm Beads** | `Do` habit rows | Real streak consistency + Never-Miss-Twice amber halo. |
| **Drifting Task Whisper** | `Do` folded curtain | Which pending errand is slipping untouched (`staleDays`). |
| **4-State Muscle Map + Progress Sheet** | `Fit -> Body` | Which muscles are for today, fresh, resting, or getting missed over days/weeks. |
| **Time-Scrub Horizon Dial + `+N days`** | `Fit -> Body` | Baseline vs Today vs future physique + exact cost of skipping a lift. |
| **Live Expected-vs-Actual Recalibration** | `Fit -> Workout` | Real `e1RM` performance dynamically adjusting next set / next week. |
| **Sculpted Equilibrium Arc + Glass Vessels** | `Fit -> Fuel` | Exact kcal deficit/surplus and macro fill with physical light and fluid. |
| **Breathing Micronutrient Orbs** | `Fit -> Fuel` | Low nutrients glow warm amber naturally without tutorial copy. |
| **14-Day EMA Curve + Ghost Compare Slider** | `Fit -> Check-in` | True weight direction (ignoring water swings) + visual change over time. |
| **7-Day Horizon Rhythm Ribbon** | `Plan -> Week` | Heavy vs balanced days at a glance with 1-tap rebalance. |
| **Pillar-Contextual `+` Button** | Bottom bar everywhere | Opens Meal Logger on `Fuel`, Camera on `Check-in`, Bottle Shelf on `Care`, Sculpt on `Body`, Quick Capture on `Do` and `Plan`. |

---

## 3. Complete Screen & Cross-Device Interaction Matrix

| Surface | Key Interactive Controls | iPhone | Android (M3E) | iPad | Mac | Web (PWA) | Watch / Wear OS |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **`Do`** | Momentum ring, 7-day beads, Focus 3, Sort lenses, `What now?`, Zen | Full sheet + Dynamic Island | Predictive Back + Live Update | Split view + `PencilKit` OCR | Main window + `MenuBarExtra` | Responsive list + `Cmd+K` | Habit quick-check widget/tile |
| **`Plan`** | `Today` arc + open slots, `Week` rhythm ribbon, `Horizons` 4-stone track | Underlined zoom tabs | Shared bounds transition | Side-by-side Day + Week | 2-column calendar grid | Desk planner | Next anchor complication |
| **`Fit Body`** | 4-state map, Sculpt sliders, `Progress` sheet, Time-Scrub + `+N days`, Loc swap | `#0B0D12` Obsidian + Haptics | `#0B0D12` + Expressive springs | Split Twin + Week volume | Twin + History panel | Read + plan workouts | Today's target muscle tile |
| **`Fit Workout`** | Swipe figure, Posture overlay, Voice Buddy, live `e1RM`, Exercise Detail | `< Your Body` + Live Activity | `< Your Body` + Ongoing bar | Wide stage + set log | Review & program edits | Log review & PR charts | Standalone wrist logger (`Crown` / vibrate) |
| **`Fit Fuel`** | Equilibrium Arc, Glass Vessels, Nutrient Orbs, Live Meal Logger | Instant voice/plate/search | Instant voice/plate/search | Wide meal log + vessels | Recipe & grocery desk | Fast keyboard meal log | Water & quick kcal glance |
| **`Fit Care`** | `AM / PM` aura, 4-Night cycle, Conflict guard, `3m` timer, Bottle Shelf | `WeatherKit` + `Vision` INCI | Weather API + `ML Kit` INCI | Wide routine & shelf | Product shelf audit | Shelf & routine sync | Gentle `3m` rinse tap |
| **`Fit Check-in`** | 14-day EMA curve, inline weight stepper, Ghost Compare, Camera Vault | Face ID Vault | `BiometricPrompt` Vault | Side-by-side compare | Trend review only | Trend review only | Quick morning weigh-in |
| **`Zen`** | Living `Mindful pause` / `Deep lock`, pebble breath, VIP-safe digest | `FamilyControls` + `AlarmKit` | `UsageStats` + `ProgressStyle` | Split Focus + paper | Focus timer & quiet mode | Clean workspace (`app.polymath.so/today`) | Breathing pulse + haptic tap |
