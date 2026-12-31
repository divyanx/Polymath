# Polymath v2 Design System

Calm, minimal, physical personal suite across three pillars: **Do**, **Plan**, and **Fit** (`Body`, `Fuel`, `Care`, `Check-in`), plus **Zen** focus mode.

## 1. Borderless Tonal Glass & Open Space Law (Strict)
Never draw wireframe card boxes (`border: 1px solid`) and never draw horizontal divider lines (`border-top`, `border-bottom`, `divide-y`, underlined tab bars, or left-border callout bars) between rows or sections.

- **Light Silk Daylight (`Do`, `Plan`, iPad, Mac, Web):**
  - Canvas: `#F5F6FA` (`#F2F6FC` on Android M3E)
  - Floating surface: `#FFFFFF` borderless luminous squircle (`border-radius: 18px` to `24px`, `box-shadow: 0 1px 2px rgba(15,23,42,0.03), 0 8px 24px -12px rgba(15,23,42,0.085)`)
  - Subtle tinted surface: `rgba(15,23,42,0.042)` (zero border)
  - Separation: generous whitespace (`8px` between rows, `20px` to `24px` between sections)

- **Dark Atmospheric Obsidian Glass (`Fit`: `Body`, `Fuel`, `Care`, `Check-in`, Workout, dark sheets):**
  - Canvas: `#090B10` bathed in soft top ambient radial mood glow (coral on Body/Workout, emerald on Fuel, moonlight-teal or morning-gold on Care, twilight-emerald on Check-in)
  - Floating glass surface: `linear-gradient(180deg, rgba(255,255,255,0.072) 0%, rgba(255,255,255,0.030) 100%)` with subtle top specular catchlight `box-shadow: inset 0 1px 0 rgba(255,255,255,0.095)` and zero side or bottom strokes
  - Separation: whitespace (`8px` between rows, `18px` to `22px` between sections)

- **Modern Segmented Pill Navigation:**
  - Replace all underline tab bars with frosted rounded-full pill tracks (`seg-light` / `seg-dark`) and elevated pill thumbs.

## 2. Typography
- Clean semibold geometric sans everywhere (`SF Pro Display`, `Plus Jakarta Sans`, `Inter`, `font-weight: 600`, `letter-spacing: -0.03em`, `tabular-nums` for numbers and clocks).
- Zero condensed serif headings (`Instrument Serif` permanently retired).
- Zero monospace UI fonts, zero middot chains, zero ellipses, zero colon pills, zero tutorial hints, zero em or en dashes.

## 3. Accent & Mood Colors
- **Do:** Cobalt `#2563EB`
- **Plan:** Warm Amber `#D97706`
- **Fit:** Coral `#FF5A36`
- **Zen & Care PM:** Calm Teal `#0D9488` / `#2DD4BF`
- **Balance & Fuel:** Emerald `#10B981`
- **Low / Attention:** Amber `#F59E0B`

## 4. Suite Scope
Strictly 3 pillars (`Do`, `Plan`, `Fit`) and 6 native surfaces (`iPhone`, `Android M3E`, `iPad`, `Mac`, `Web Workspace`, `Apple Watch + Wear OS`). Zero AI agent or external orchestration screens.
