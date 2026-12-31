# Polymath Smart Priority and Zen Mode Specification

This document explains how Polymath helps you decide what to do first, hides low-priority clutter, and blocks distracting apps and notifications while staying simple to use.

---

## 1. Zero-Form Metrics-Based Prioritization

Most task apps ask you to fill out urgency sliders, impact tags, and effort dropdowns for every task. People stop doing that after three days.

Polymath computes a quiet `0 to 100` Priority Score automatically from signals the task already has:

| Signal | Weight | Where it comes from (zero extra typing) |
| :--- | :--- | :--- |
| **Goal Impact** | `35%` | Linked to a yearly goal in `Polymath Plan`, or boosted with 1 tap. |
| **Deadline Urgency** | `30%` | Rises smoothly as the due date gets closer. Based on **Temporal Motivation Theory** (a psychology model showing that nearby deadlines drive more action than distant ones). |
| **Energy and Window Fit** | `20%` | Matches your current circadian energy state (`Peak` or `Low`) and next open calendar gap. |
| **Ease / Quick-Win Bonus** | `15%` | Increases automatically when you only have 15 to 20 free minutes. |

### One-Tap Priority Lens Switcher

One quiet pill beside the `FOCUS` label lets you view your tasks through five proven methods without changing the calm layout:

1. **Smart Score (Default):** Sorts by the weighted `0 to 100` score above.
2. **Eisenhower Matrix:** Groups tasks into 4 clear buckets:
   - `Q1 Do Now` (urgent and important)
   - `Q2 Schedule` (important, not urgent)
   - `Q3 Quick win` (short low-friction task ready to batch or clear)
   - `Q4 Fold / Drop` (automatically hidden below the curtain)
3. **Impact / Effort (`ICE`):** Ranks tasks by **ICE scoring** (a simple product scoring ratio of Impact, Confidence, and Ease).
4. **Eat the Frog:** Puts the hardest cognitive task first during your morning peak energy window.
5. **Quick Wins:** Surfaces tasks under 15 minutes to build fast early momentum.

### Transparent Reason on Tap (No Clutter by Default)

Each Focus row shows at most one tiny metric chip (for example: `94`, `Q1`, or `ICE 9.2`).
Tapping that chip reveals one plain-English line and two actions:
- Example: `Score 94 · Linked to Game Goal · Due Fri · Matches peak`
- Actions: `Boost` (locks near the top today) or `Snooze` (moves below the curtain).

---

## 2. Automatic Low-Priority Folding (Keeping Today Clean)

Cluttered lists trigger **Choice Overload** (a well-studied drop in action when people face too many choices at once).
Polymath hides low-priority work by default without deleting it:

- **Focus 3 Curtain:** `Polymath Do` shows your `Habits` and only your top `3` Focus tasks.
- **One Quiet Folded Line:** Every errand, `Q4` task, or lower-score backlog item folds automatically into a single line: `5 lower-priority hidden · Show`. Tapping unfolds or folds it instantly.
- **Gentle Stale Review (`7+` days):** Tasks left untouched for 7 or more days never turn angry red. They group into one calm review card (`Still worth doing?`) with three buttons: `Keep`, `Reschedule`, or `Drop`.
- **Full Zen Hide:** When Zen Mode starts, Polymath hides habits, low-priority tasks, and tab bars. Only the 1 active focus task stays on screen.

---

## 3. Cross-Platform Zen Mode (App Shielding and Curated Notifications)

### Why Mindful Friction Beats Hard Locks

Punitive hard locks often make users disable the blocker when they feel stressed.
In a 6-week field study published in *PNAS*, researchers from Heidelberg University and the Max Planck Institute studied the app *One Sec*.
Adding a short breathing pause and a clear dismiss button cut distracting app opens by **57%** overall.
Users skipped opening the distracting app about 36% of the time right at the prompt, and initial urge attempts dropped 37% over time.
This pattern is called **Mindful Friction** (a short deliberate pause that shifts the brain from automatic impulse to conscious choice).

### Two Simple Shield Modes

1. **Mindful Shield (Default):** Opening a blocked app shows a calm frosted Polymath screen with your active task, remaining timer, and a 5-second breathing ring. The large main button is `Return to Focus`. A tiny secondary option (`2m peek`) unlocks only after the 5-second pause ends.
2. **Deep Lock:** Blocks chosen apps and websites completely until the timer ends, with zero peek button. Useful for exams, deep coding sprints, or bedtime wind-down.

---

## 4. Exact Native OS Architecture (Store-Compliant)

### iPhone, iPad, and Mac (Apple Frameworks)

| Capability | Apple API | Important Notes |
| :--- | :--- | :--- |
| **App selection & privacy** | `FamilyControls` (`FamilyActivityPicker`) | Returns opaque encrypted tokens. Polymath never reads the names of your private installed apps. |
| **Blocking apps & web domains** | `ManagedSettings` (`ManagedSettingsStore`) | Shields selected apps, categories, and websites immediately during Zen Mode. |
| **Custom Polymath Shield UI** | `ShieldConfigurationDataSource` extension | Replaces Apple's default gray screen with the frosted Polymath Mindful Shield. |
| **Automatic Zen schedules** | `DeviceActivity` (`DeviceActivityMonitor`) | Runs morning focus or bedtime blocks in the background even if Polymath is closed. |
| **Curated notifications** | `SetFocusFilterIntent` (Apple Focus Filters) | Ties Zen Mode to System Focus. VIP contacts and alarms pass through; noisy apps wait in Apple Scheduled Summary. |
| **App Store approval gate** | `com.apple.developer.family-controls` | Must request the distribution entitlement from Apple early and map it onto every extension bundle ID to avoid Guideline 2.5.1 rejection. |

### Android (Google Play Store Compliant)

> **Critical Play Store Policy Rule:** Polymath does **not** use `AccessibilityService` to block apps. Google Play restricts `isAccessibilityTool = true` strictly to disability assistance tools and rejects or suspends app blockers that use it.

| Capability | Android API | Important Notes |
| :--- | :--- | :--- |
| **Foreground app detection** | `UsageStatsManager` (`PACKAGE_USAGE_STATS`) | Permitted for digital wellbeing apps. Polls foreground launches (~500ms to 800ms) after a clear in-app disclosure screen before opening system settings. |
| **Zen background service** | Foreground service (`specialUse`) | Displays a persistent notification that also serves as the **Android 16 Live Update** Zen countdown pill. |
| **Mindful Shield overlay** | `SYSTEM_ALERT_WINDOW` | Draws the frosted Polymath breathing pause or Deep Lock screen over the blocked app. |
| **Curated notifications** | `NotificationListenerService` + `NotificationManager.setInterruptionFilter()` | Runs 100% on device with zero cloud upload. Allows VIP contacts, phone calls, alarms, and calendar reminders. Holds distracting apps locally for the post-Zen Digest. |

### Mac and Web Sync Broadcast

When you start Zen Mode on iPhone or Android, Supabase and PowerSync broadcast one small session state (`zen_until`, `shield_mode`, `active_task_title`) to your other signed-in devices:
- **macOS:** Engages the linked macOS Focus Filter and optional local domain shield.
- **Web companion:** Optional lightweight browser extension uses `declarativeNetRequest` (Chrome/Safari standard rule blocking) to shield distracting sites on desktop tabs too.

---

## 5. Extra Quiet Focus Helpers (Zero Clutter)

- **Curated Notification Digest:** When Zen ends, one clean summary card appears: `4 held while you focused: 2 Slack, 1 Instagram, 1 News`. Buttons: `Clear all` or `Review`.
- **Optional Ambient Soundscape:** Toggle soft rain or brown noise directly inside the active Zen screen. Off by default. Respects the hardware Silent switch.
- **One-Tap VIP Passlist:** Choose once who can always break through (Family, Calls, and Calendar reminders).
- **Zen Auto-Link with `What now?`:** Inside `"What now?"`, one small switch (`Enable Zen Shield`) starts the timer and shields distracting apps together in a single tap.
