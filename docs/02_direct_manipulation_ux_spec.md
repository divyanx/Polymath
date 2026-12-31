# Polymath Direct Manipulation & Anti-Slop UX Specification

This document locks two strict design rules for every screen in Polymath:
1. Zero UI slop: no monospace fonts on consumer screens, no dots or ellipses, no stat chains stuffed with middots, no colon pills, no dev or study jargon, and no crowded button bars.
2. Direct manipulation everywhere: touch, tap, drag, and swipe the visual object itself instead of clicking through rows of buttons, dropdowns, and pickers.

---

## 1. Anti-Slop Visual, Copy & Typography Rules (Strict User-Screen Laws)

These patterns look artificial and developer-made. All of them are permanently banned inside Polymath app screens:

- **Zero monospace fonts anywhere in UI:** Never use `ui-monospace`, `SF Mono`, `JetBrains Mono`, `Menlo`, or `font-mono` on pills, labels, badges, or copy. Modern sans-serif fonts (`SF Pro`, `Plus Jakarta Sans`, `Inter`) already include `tabular-nums` so live timers (`01:16`) and weights (`28 kg`) align cleanly while still feeling calm and human.
- **Elevated typography pairing:**
  - **Display Headings** (`SF Pro Display` / `Plus Jakarta Sans` / `Inter`, semibold, tight `-0.03em` tracking) for clean confident screen titles (`Monday`, `Today`, `This Week`, `Horizons`, `Your Body`, `Fuel`, `Evening Care`, `Check-in`) and calm Zen cues (`Breathe in`, `Let go`). Never use spindly condensed serif fonts in the app UI.
  - **Clean Geometric Sans** (`SF Pro` / `Plus Jakarta Sans` / `Inter`) in lighter, airier weights with generous spacing for tasks, sets, numbers, and meal rows.
- **Zero ellipses (`...`):** Never write `"Breathe... 5s"` or `"Inhale... Top-off... Exhale"`. Write calm complete words (`Breathe in`, `Let go`).
- **Zero middot chains (`·`):** Never cram three facts onto one line (`Score 94 · Urgent fix · High impact`). Give one clear fact per spot or use quiet spatial separation.
- **Zero colon key-value pills:** Never show `Voice: Soft`, `Haptic: Double-tick`, or `Tempo: 3-1-1` inside boxed chips.
- **Zero glowing cyan or terminal-bordered pills:** Never render bright neon-teal outlines around labels like `Instagram is shielded`. Use calm plain text (`Instagram paused`).
- **Zero engineering or study jargon on screen:** Keep words like `Stanford 2023`, `Heidelberg / Max Planck`, `2.5D Rive`, `< 150 KB`, `Vision 3D / MediaPipe`, `Kokoro`, `IFCT + USDA`, `HealthKit`, and `ManagedSettings` strictly inside engineering plans, never on the user's phone.
- **Zero visible credits or coin-slot labels:** Never show per-button pricing or usage meters anywhere in `Do`, `Plan`, or `Fit`. Every built-in helper feels naturally quiet and included.
- **Zero redundant tab-name headings:** Never repeat `Do`, `Plan`, or `Fit` as a giant top-left title when the bottom bar already shows which tab is active. Always use living contextual headings (`Monday`, `Today`, `This Week`, `Horizons`, `Your Body`, `Fuel`, `Morning Care`, `Evening Care`, `Check-in`). The back button inside an active `Fit` workout always returns to `Fit` Home (`Your Body`), never across pillars to `Do`.

---

## 2. Realistic Custom Digital Twin (Never Always Ripped)

Fitness apps often show every user a shredded 6% body-fat statue. That feels fake for beginners and discourages real progress. Polymath gives every user their **own honest starting body** that changes realistically over time:

- **Supports every real body shape:** Slim, average, softer/higher body fat, curvy, broad-shouldered, tall, or compact. Never defaults to a shredded bodybuilder.
- **Two easy ways to create your body:**
  1. **Private 2-Photo Match (on-device):** Take a quick front and side photo. Local on-device pose detection (`Vision` / `MediaPipe`) reads silhouette proportions (shoulder width, waist, hips, limb thickness, torso depth) with zero cloud upload and sets the body shape automatically.
  2. **Game-Character-Creator Sculpt (no photos needed):** Drag directly on body areas or slide 6 calm handles (`Height`, `Body Fat`, `Shoulders`, `Waist`, `Upper Muscle`, `Lower Muscle`) to match your real physique in 15 seconds.
- **Muscles grow and lean out with real progress:**
  - Logged progressive overload sets gradually add subtle, realistic volume to trained muscle groups over weeks.
  - Sustained calorie deficit from your Adaptive TDEE gradually softens body-fat volume around the waist and torso.
  - A calm timeline scrubber (`Day 1`, `Week 8`, `Today`, `Goal`) lets you replay real change without fake filters.
- **Phone-light delivery:**
  - Your everyday Home Twin runs as a tiny `< 200 KB` **2.5D Rive (`.riv`)** morphable rig at `120 FPS` and under `1%` battery.
  - The full 3D `MPFB2` CC0 Character Creator (`~2.5 MB` mesh with 12 morph targets) opens **only inside the Sculpt screen**, saves 12 tiny numeric values to `polymath_user.sqlite`, updates the Home Twin, and releases GPU memory immediately on close.

---

## 3. Direct Manipulation Everywhere (70% Fewer Buttons)

The best interfaces feel physical. Instead of piling buttons around content, the object itself becomes the control:

### A. `Fit` Home: Unified Obsidian Glass (`#090B10`), 4-State Body Twin & Time-Scrub Horizon Dial
- **Unified `#090B10` Obsidian Glass:** ALL `Fit` surfaces (`Body`, `Fuel`, `Care`, `Check-in`, Active Workout, Meal Logger, Exercise Detail, Bottle Shelf, Camera Vault) share the exact same `#090B10` deep obsidian canvas bathed in soft per-tab ambient radial light, with borderless frosted Obsidian Glass surfaces (`linear-gradient` fill + subtle top `inset` catchlight, zero wireframe borders, zero horizontal divider lines), `#F4F6FA` ink, and a dark floating bottom capsule. Crossing from `Do` or `Plan` runs the Daylight-to-Obsidian Eclipse once; switching inside `Fit` glides smoothly with zero jarring white flash.
- **Clean 2-row header with segmented pill navigation:** Row 1 holds the clean semibold sans title (`Your Body`, `Fuel`, `Morning Care` / `Evening Care`, `Check-in`) and the single right-side action (`Gym` location pill on `Your Body`, quiet `kcal` total on `Fuel`, `AM / PM` segmented pill on `Care`). Row 2 holds a full-width frosted segmented pill (`Body`, `Fuel`, `Care`, `Check-in`) with zero divider line underneath so no label ever clips on a `393px` phone.
- **At-a-Glance 4-State Body Twin & Muscle-Wise Progress:** Tap muscles directly on your custom body (`Chest`, `Shoulders`, `Back`, `Quads`, `Arms`) to build today's workout. Color states read in 1 second: Coral pulse = Today's target, Emerald = Fresh & recovered, Muted slate = Resting, Warm Amber pulse = Due / getting missed this week. Tapping `Progress` opens the **Muscle-Wise Progress Sheet** (`This Week` / `4 Weeks`) showing micro-arcs, 4-week strength sparklines, and 1-tap `+ Add to today` for lagging groups.
- **Drag left or right on your body** to turn between Front and Back.
- **Tactile Time-Scrub Horizon Dial + `+N days` Drift:** Sits directly below the Body Twin (`Day 1 -> Today -> +3 mo -> +6 mo -> Goal`). Scrubbing left replays your starting baseline; resting at `Today` lets you tap muscles to build the session; scrubbing right smoothly fast-forwards your projected physique with a subtle future rim-light aura and live weight/date whisper (`Jul 18, 2027`). Skipping a session shifts the Goal date out constructively (`+2 days` in warm Amber) while completing today pulls it back. A subtle plain-text `Sculpt` link opens live interactive sliders.
- One clean bottom action button starts the workout (`Start Chest & Shoulders`, `32 min`).

### B. `Fit` Active Exercise Stage: Zero Button Clutter
- Replaces top tab walls, exercise chip carousels, `360° / Muscle Map / AR` button rows, and boxed spreadsheets.
- **Swipe left or right directly on the moving athlete** to move to the previous or next exercise (3 tiny whisper-subtle dots show position).
- **Drag horizontally across the athlete** to smoothly inspect the Side form angle.
- **Tap a muscle on the athlete** to see subtle muscle load feedback.
- **Tap weight or rep numbers** to dial them vertically like a smooth wheel.
- **Swipe a set row right** to log the set and start the rest timer automatically.
- Only **2 quiet corner line icons** sit in the top-right: soft sound wave (Voice Buddy) and minimal camera outline (Posture Check).

### C. `Zen` Breathing: Zero Chrome
- Replaces segmented tech bars, `Voice: Soft` pills, `Haptic: Double-tick` pills, and study citations.
- The **floating matte mineral pebble IS the control**. It gently expands and softens with each breath.
- One calm sans word fades beneath it (`Breathe in`, `A little more`, `Let go`) with one gentle plain line underneath (`Double inhale, then slow release`).
- **Swipe left or right on the pebble** to switch rhythm (`Calm Sigh`, `Box`, `Sleep`, `Deep Rest`).
- **Long-press the pebble** to toggle soft voice or haptic pacing.
- One clean white button at the bottom: `Return to Focus`.

### D. `Fit Fuel`: Sculpted Equilibrium Arc, Liquid-Glass Macro Vessels & Living Nutrient Orbs
- Lives on the unified `#0B0D12` Obsidian Studio with zero flat vertical pill bar charts and zero tutorial hint text (`"Tap any amber bar..."` is permanently banned).
- **Sculpted Equilibrium Arc Hero:** `220deg` dark precision gauge with subtle studio rim ticks, glowing emerald arc fill, breathing tip halo, centered `kcal left` numeral, and live balance state (`420 deficit`, `Balanced`, or `Surplus`).
- **3 Frosted Liquid-Glass Macro Vessels (`Protein`, `Carbs`, `Fat`):** Side-by-side `#141821` dark glass vessels with glowing rising liquid fills, crisp meniscus highlights, bold logged grams (`134g`), and quiet remaining grams (`26g left`).
- **5 Living Micronutrient Orbs (`Fiber`, `Iron`, `B12`, `Zinc`, `Omega-3`):** Precision circular rings. Healthy (`>= 70%`) glow calm emerald; low (`< 70%`) breathe warm Amber to invite tapping naturally. Tapping any orb unfolds one dark contextual dinner fix that updates the meals, vessels, orbs, and Equilibrium Arc live.
- **Complete Interactive Meal Logger:** Pillar-contextual `+` (or `+ Log meal`) opens search (`IFCT 2017` / `USDA`), natural-language meal parsing (`"2 roti, palak dal, curd"`), camera plate scan, and barcode scan across `Breakfast / Lunch / Dinner / Snack`.

### E. `Fit Check-in`: 14-Day EMA Weight Curve & Interactive Ghost Compare Stage
- Replaces plain 2-box stat grids and paragraph essay cards.
- **14-Day Smoothed Trend Weight Curve:** Plots 14 daily weigh-in micro-dots beneath one calm glowing emerald EMA spline, with inline `-0.1 / +0.1 kg` adjustment updating the curve and weekly delta live.
- **Interactive Ghost Overlay Compare Stage (`Body`, `Skin`, `Hairline`):** Working **Before/After drag-compare slider** (`Day 1` vs `Today`), biometric-locked `Private vault` badge, `14d streak` ribbon, and full Ghost Overlay Camera sheet with alignment silhouette guide.

### F. `Do` & `Plan`: At-a-Glance Rhythm, Pure Paper Gestures & Calm Horizons
- **On `Do`:**
  - **Today's Momentum Ring** sits beside `Monday` in the canopy header, filling smoothly as Habits + Focus anchors complete.
  - **7-Day Habit Rhythm Beads** sit cleanly beside each streak (`14d`, `3/wk`, `9d`) with a subtle warm Amber Never-Miss-Twice halo when a streak is at risk.
  - Pull down anywhere on `Do` to write a new task straight on the sheet; drag into Focus 3 or tuck downward. The folded curtain shows a calm Amber `"1 drifting"` cue if stale errands sit untouched.
  - Zero `Eisenhower` pills, zero `Q1 / Q2 / Q3` spreadsheet badges, zero `Score 94` chains on the calm surface.
- **On `Plan` (Three calm zoom levels: `Day`, `Week`, `Goals`):**
  - Clean semibold sans living heading (`Today`, `This Week`, `Horizons`) paired with three minimal underlined text tabs (`Day`, `Week`, `Goals`).
  - **`Plan -> Day` (Energy-Matched Timeboxing):** Interactive warm-Amber Daylight Energy Arc (`8 AM` to `8 PM`) with a golden breathing peak bead, suite-connected vertical hairlines (`Cobalt` Do, `Amber` Plan, `Coral` Fit, `Sage` Zen), and inviting open-slot paper gaps where one tap drops today's top goal step straight into Apple or Google Calendar.
  - **`Plan -> Week` (Horizon Rhythm Ribbon):** Replaces generic vertical bars with a sculptural 7-day weighted load ribbon (`Mon` to `Sun`) and daily pace dots. Tap any day to inspect its key anchors. Heavy days glow soft warm Amber (`Heavy day`); one tap moves a flexible task onto a calmer day and rebalances the ribbon immediately.
  - **`Plan -> Goals` (Visual Horizon Stepping-Stones):** Maximum 3 active long-term horizons. Each card shows a calm target date and pace whisper (`June 2027`, `On pace` or `Needs a slot`), an interactive **4-Milestone Stepping-Stone track** (active stone breathes gently), one active next step paired with a 1-tap `Slot 11:00` action, a quiet linked habit note, and a whisper-quiet inline `Shape next week` text link.
- **Pillar-Contextual `+` Quick Capture:** Tapping the floating `+` adapts directly to context: opens `Meal Logger` on `Fuel`, `Ghost Camera` on `Check-in`, `Bottle Shelf` on `Care`, `Body Sculpt` on `Body`, and `Quick Capture` on `Do` and `Plan`.

---

## 4. Cluttered UI vs Direct Manipulation Summary

| Screen | Retired Cluttered Pattern | New Direct Manipulation Pattern |
| :--- | :--- | :--- |
| **`Zen` Breathing** | Monospace pills, `...` ellipses, segmented bars, study tags | Floating matte pebble + 1 calm word + swipe rhythm |
| **`Fit` Home** | Split dropdowns, shredded static statue, light/dark flicker | Unified `#0B0D12` Obsidian Studio, 4-state Body Twin, `Progress` sheet, Time-Scrub Horizon Dial + `+N days` |
| **`Fit` Sculpt** | Long body-type quiz forms | Private 2-photo match OR live drag/slide sculpt drawer |
| **`Fit` Workout** | 4 stacked pill rows, 9+ visible buttons, boxed table | Swipe figure, `< Your Body`, live Posture overlay, dynamic `e1RM` adjustment, Exercise Detail sheet |
| **`Fit` Fuel** | Flat vertical pill bar charts, tutorial hint lines | Equilibrium Arc, 3 Liquid-Glass Macro Vessels, 5 breathing Nutrient Orbs, Live Meal Logger |
| **`Fit` Check-in** | Plain 2-box stat cards, paragraph essay card, stub button | 14-day EMA Weight Curve, inline stepper, Ghost Before/After drag-compare slider, Camera Vault |
| **`Do` Today** | `Q1/Q2/Q3` tags, `Score · Urgent · Impact` chains, top pills | Today Momentum Ring, 7-day habit rhythm beads, drifting cue, Focus 3 curtain |
| **`Plan` Week & Goals** | Flat vertical bar chart, bullet walls, crowded cards | 7-day Horizon Rhythm Ribbon, 4-stone horizon track, pace whisper, one-tap `Slot 11:00` |

---

## 5. Cross-Pillar Switching & Motion Transitions

Because `Do`, `Plan`, `Fit`, and `Zen` live inside one fast app, switching between them should feel like moving through connected physical rooms rather than hard-cutting between separate web pages.

### A. Elastic Navigation Capsule Morph
- One floating pill capsule glides physically behind the active icon inside the bottom bar using a calm spring (`response 0.34s`, `damping 0.78`).
- The capsule color morphs smoothly to match the destination mood: Ink / Cobalt Glass (`#2563EB`) for `Do`, Horizon Amber (`#D97706`) for `Plan`, and Coral-Ember (`#FF5A36`) for `Fit`.
- Screen content shifts subtly by `18px` in the direction of travel (`Do` to `Plan` slides left; `Plan` to `Do` slides right) with a gentle settle so the user always knows where they came from.

### B. Daylight-to-Obsidian Atmospheric Eclipse (`Do` / `Plan` to `Fit`)
- Crossing from light paper (`#FFFFFF`) into the dark `Fit` studio (`#0B0D12`) triggers a `320ms` radial light-curtain iris expanding directly out of the tapped `Fit` pill.
- Returning from `Fit` back to `Do` or `Plan` blooms clean daylight outward from the tapped pill back to `#FFFFFF`.
- The destination hero settles softly from `scale 0.96` to `1.0` once the curtain clears so there is zero harsh white-to-black flash.

### C. Shared-Element Hero Continuity (Native on Every Platform)
Instead of fading out one screen and fading in another, key objects physically carry forward:
- **`Do` `"Strength training"` row to `Fit` workout:** the Coral dot and row card expand smoothly into the dark active `Fit` header and exercise stage.
- **`Your Body` `"Start"` button to Exercise 1:** the highlighted Coral muscle figure glides directly into the active exercise stage while the bottom action pill settles into the active set bar.
- **`Zen` crescent button to Breathing screen:** the calm dusk slate canvas (`#0E131B`) expands smoothly while the matte mineral pebble blooms softly (`480ms`) into center focus.

Native platform APIs power every transition:
- **Apple (iOS, iPadOS, macOS):** SwiftUI `matchedGeometryEffect` plus `navigationTransition(.zoom(...))` with Liquid Glass capsule morphing and `MeshGradient` tint crossfades.
- **Android (M3 Expressive):** Compose `SharedTransitionLayout` with `sharedBounds`, `MotionScheme.expressive()` spring tokens, `RuntimeShader` tint blends, and **Predictive Back** drag-to-shrink preview.
- **Web (`PWA`):** `document.startViewTransition` where supported, with a clean GPU-only CSS compositor fallback (`transform`, `opacity`, `clip-path`).

### E. Sound & Haptic Switch Signatures
Every pillar crossing pairs a tiny distinct touch cue (respects Silent mode and the `Off / Subtle / Expressive` toggle):
- **`Do` to `Plan` (paper plane shift):** whisper-soft paper-slide tick (`selection` haptic).
- **Light (`Do` / `Plan`) to Dark (`Fit`) or back:** muted warm low studio settle (`medium` soft impact haptic).
- **Any screen to `Zen`:** calm rising breath swell (`PRIMITIVE_SLOW_RISE` / soft CoreHaptics wave).

### F. 120 FPS GPU-Only Budget & Reduced Motion
- Animate strictly compositor-safe properties: `transform`, `opacity`, `clip-path`, and GPU shaders (`MeshGradient` / `RuntimeShader`). Never animate layout geometry (`width`, `height`, `top`, `left`, `margin`) during a switch.
- All cross-pillar transitions finish inside `320ms` to `480ms` with zero input blocking (a fast second tap immediately redirects the spring).
- **Reduced Motion & Low Power Mode:** swap directional slides, eclipses, and blooms automatically to a crisp `160ms` opacity crossfade.

---

## 6. Subtle Ambient Living Motion & Contextual Living Cards

Instead of static boxes, key surfaces carry slow biological motion (`3.6s` to `8s` cycles using GPU-only `transform` and `opacity`) and reflect real live state. Everything pauses automatically in the background, Low Power Mode, and Reduced Motion.

### A. Subtle Living Pulses Across the Suite
- **`Zen` setup sheet:** Soft sage-teal radial breathing wash drifting behind the top header plus a pulsing sage pebble dot next to the `Zen` title.
- **`Plan` (`Day` & `Horizons`):** Gentle golden solar halo breathing behind the Energy Arc peak bead, a pulsing amber dot on the peak open slot, and a quiet breathing ring around the active Horizon stepping-stone.
- **`Fit` & `Care`:** Warm Coral breath around selected muscle hotspots on `Your Body`, subtle emerald halo around the `Fuel` balance bead, warm-pearl `AM` or calm cool-mist `PM` living wash on `Care`, and a live water-ripple ring around the 3-minute scalp leave-on timer.
- **`Do`:** Calm amber `"1 drifting"` dot on the folded curtain whenever stale errands sit untouched, plus live Momentum Ring fills as habits and focus anchors complete.

### B. Contextual Living Cards (Replacing Static Option Boxes)
- **`Mindful pause` card (`Zen` setup):** Living concentric sage breath ripple in the corner, tinted soft sage wash when active, showing real context (`5s breath before opening` and live app/alert summary).
- **`Deep lock` card (`Zen` setup):** Sculpted matte obsidian-slate surface when selected with a minimal lock glyph and live calculated finish time (`Sealed until 10:06`, updating instantly as you pick `25`, `45`, or `60 min`).
- **`What now?` pick card:** Soft Cobalt breathing wash paired with the live finish-time window (`Fits 9:41 to 10:11`) moving directly with the duration ruler.
- **`Care` daily context card:** Shifts between sunlit amber `AM` UV/humidity guidance (`UV 7, dry air`) and calm evening `PM` Skin Cycling + active-conflict protection (`Night 2 of 4, Retinoid`).
