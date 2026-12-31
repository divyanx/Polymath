# Polymath v2 Blueprint

Calm, minimal, physical personal suite across three pillars: **Do**, **Plan**, and **Fit** (`Body`, `Workout`, `Fuel`, `Care`, `Check-in`), plus **Zen** focus mode.

This branch (`v2/blueprint`) replaces the legacy v1 code with the finalized Polymath v2 design system, engineering specs, interactive Review Hub prototype, Google Stitch screens, and web art assets so Stage 1 development can begin cleanly on a personal Mac.

## Folder layout

- `DESIGN.md`: Borderless Tonal Glass & Open Space design law, typography, color tokens, and suite scope.
- `HANDOFF.md`: Self-contained handoff brief for starting Stage 1 native SwiftUI + shared Rust build.
- `docs/01` to `docs/09`: Canonical specs covering feature map, direct manipulation UX, sensory art, focus/Zen, Fit/nutrition/Care/mind, digital twin pipeline, single-app optimization, cross-platform plan, and tech stack/HLD/LLD/SDKs.
- `review_hub/`: Interactive multi-device HTML prototype (`v=21`), visual kit gallery, and all 9 plans viewer.
- `stitch/`: Exact snapshot of all 22 finalized Google Stitch HTML screens, `DESIGN.md`, and all 7 referenced images so every screen opens offline.
- `assets/art/`: Compressed finalized artwork including the 3-pillar optical-glass icon lineup (`brand_icons_v3.jpg`), daylight canopies, Fit studio renders, and Zen shield art.

## Local preview

Serve the interactive Review Hub from the repo root:

```bash
python3 -m http.server 4173 -d review_hub
```

Then open `http://127.0.0.1:4173/` in a browser.

## Google Stitch project

Live canvas with all 22 screens and docs:
https://stitch.google.com/projects/2197121570399994121

## Canonical specs

1. `docs/01_master_feature_and_interaction_map.md`
2. `docs/02_direct_manipulation_ux_spec.md`
3. `docs/03_sensory_and_art_spec.md`
4. `docs/04_focus_and_priority_spec.md`
5. `docs/05_fit_nutrition_mind_spec.md`
6. `docs/06_build_factory_and_digital_twin_spec.md`
7. `docs/07_single_app_optimization_spec.md`
8. `docs/08_cross_platform_plan.md`
9. `docs/09_tech_stack_hld_lld_sdk_spec.md`
