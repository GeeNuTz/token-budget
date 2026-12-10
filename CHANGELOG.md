# Changelog

## [1.5.7] - 2026-12-10

### 🐛 Bug Fixes & Corrections
- **The changelog was appended at the bottom.** Entries for 1.5.5 and 1.5.6 sat below 1.4.1, so the newest version
  was invisible to a reader and the release gate compared against 1.4.1. The file now reads newest-first.
- **`metadata.json` still said 1.4.0** while the code was at 1.5.6; both are now in step.

### 🚀 Upgrades & New Features
- None.

### 🔌 Addons & Extensions
- Nothing new.

### 🛠️ Maintenance & Refactoring
- Nothing else changed in this release.

### 🤝 Credits & Acknowledgments
- **The new changelog-order gate** — it found this on its first run.

## [1.5.6] - 2026-12-10

### 🚀 Upgrades & New Features
- **Settings rebuilt as a preferences window:** left section list (General / Colours / About), right page per
  section, labelled rows, colour rows with swatch and hex, and a **Restore Defaults** button. Previously it was one
  long scroll of controls.

### 🛠️ Maintenance & Refactoring
- Every `cfg_*` alias kept identical, so existing configs and `kwriteconfig6` scripts keep working.
- README settings section follows the new tabs.

### 🤝 Credits & Acknowledgments
- **KDE HIG / System Settings layout** — KDE Community. The section-list-plus-page arrangement follows the pattern
  used by KDE's own configuration modules.
## [1.5.5] - 2026-12-10

### 🐛 Bug Fixes & Corrections
- **The balance was up to five minutes behind.** `BALANCE_TTL_MS` cached the API response for 5 minutes while the
  collector (and the widget) refresh every 30–60 s, so a paid-down balance kept showing the old figure labelled
  "as of HH:MM". The endpoint costs nothing, so the cache now lives 55 s and every refresh reads the real balance.

### 🛠️ Maintenance & Refactoring
- Changelog entries follow the project's five-section format from this version on.

## [1.5.4] - 2026-12-06

### Fixed — the cached fallback was never actually in place

- 1.5.1 claimed "on a failed fetch, keep the last real reading". The patch landed in a *different* `catch` block, so
  `liveBalance()` still returned `null` and the panel fell back to the hand-typed baseline — which is exactly why it
  read **$17.67 / baseline** again at 17:07.
- Both exits are now covered: an unparsable response and a failed `curl` return the cached reading with
  `stale: true`, so the panel shows `as of HH:MM UTC` instead of a baseline.

Verified: with the endpoint temporarily unreachable the collector returned the cached value; as soon as it answered it
reported `10.52 (live)` with `stale: false`.

## [1.5.3] - 2026-12-06

### Fixed — the panel was running QML from before 1.5.1

- The widget said "No API key yet — press Settings" and showed **$17.67 cached**: it was still executing the QML loaded
  when it was first added, so the 1.5.1 balance work never reached the screen. `plasmashell` was restarted, which
  reloads every widget from the installed package.
- That notice read the widget's own `apiKey` setting instead of the key the collector actually uses
  (`~/.dsh/secrets/deepseek.key`). The collector now reports `hasKey`, and the notice appears only when it is false.
- `hasKey` was first inserted into the wrong scope (`ReferenceError: hasKey is not defined`) — caught by running the
  collector before reinstalling, not after.

Verified live: `hasKey: true`, balance `10.65 (live)`, state age 11 s after the plasmashell restart.

## [1.5.2] - 2026-12-06

### Fixed — it now updates without being asked

- `token-budget-refresh.service` ran `ExecStart=/usr/bin/env node …` and died every time with **status 127**: systemd
  does not inherit the shell `PATH`, so `node` (linuxbrew) was not found. The unit now executes
  `bin/collect.sh`, a wrapper with the absolute node path.
- The timer fired **every 5 minutes**; a balance that changes between refreshes looked frozen. It is now **1 minute**,
  and `src/install.sh` writes and enables both units, so a reinstall can't leave the timer broken.
- The widget's own `executable` data source also goes through the same wrapper, so the on-screen refresh and the
  background refresh share one code path.

Verified: timer run at 09:09:33 → `state/token-state.json` written at 09:09:33, balance `10.67 (live)`, age 13 s.

## [1.5.1] - 2026-12-06

### Fixed — the balance said 17.67 while the platform said 10.67

- On a failed or throttled balance fetch the collector fell back to `pricing.json:balanceUsd` — a number typed by hand
  weeks ago — and the widget displayed it as the balance. It now falls back to the **last real reading**, labelled
  `as of HH:MM UTC`; the typed number is only used when there has never been a reading, and then it says `baseline`.
- `balanceSource` is `live` | `cached` | `baseline`, with `balanceAt` and `balanceStale`, so the panel can never present
  a stale number as current again.
- **Cost recalibrated against the platform's own total** for the same window: 8,156 requests · 3,327,371,104 tokens ·
  $14.32. Model cost was $13.9411 raw → `calibration: 1.0272` (was 1.0125).
- Request count stays a *step* count (steps that recorded usage), not the platform's HTTP request count — 7,942 vs
  8,156 is the expected difference (failed and retried calls). The widget labels it `steps` in the detail line.

## [1.4.1] - 2026-12-05

### Fixed

- **Cost was priced with one model for the whole history.** Every session was billed with whichever model the newest
  session used (`priceFor(current.model)`), so a `deepseek-v4-pro` run could be costed at flash rates. Tokens are now
  bucketed per model and each bucket is priced with its own row before the calibration factor.
- Removed a stale duplicate `const cost2 = cost * calibration` left behind by the earlier per-model refactor; it
  referenced a `cost` that no longer existed and would have thrown at runtime.
- Verified: 15 sessions, 7,556 calls, 3.15B tokens, $13.38 estimated, live balance $11.45.


One entry per release, newest first. Each release body on GitHub carries the same detail.

## 1.4.0 — 2026-11-28

- **API key field in Settings** (password field). A key entered there is used for the live balance;
  the collector also still reads `DEEPSEEK_API_KEY` and `~/.dsh/secrets/deepseek.key`.
  It is used for nothing else: one free `GET /user/balance` call, cached five minutes.

## 1.3.1 — 2026-11-28

- Peak and off-peak times are shown in **your local time zone** instead of UTC: the badge now reads
  "full price until 17:30" rather than "until 16:30 UTC", and off-peak says how long the discount
  lasts. The collector resolves the window edges with `Intl` and reports the zone it used.

## 1.3.0 — 2026-11-28

- **Bigger by default**: labels 11, body 14, title 20, big numbers 30 (was 9 / 12 / 17 / 20), wider
  popup, and a larger panel row.
- **Size presets** in the settings dialog: Small / Medium / Large set all four sizes at once.
- **Theme-aware colours**: a switch that takes accent, green and amber from the Plasma colour scheme
  instead of the palette, so the widget matches the rest of the desktop.

## 1.2.3 — 2026-11-28

- **Settings rebuilt as a proper dialog**, grouped like the widget reads: Display Options, Text Sizes,
  Palette, Status Colours, Update.
- **Colour chips**: each status colour shows a swatch you can click to open a colour picker, its hex
  value, and a field for typing one — instead of three bare text boxes.
- **Five palettes** as named presets (Aurora, Sunset, Violet, Ocean, Mono).

## 1.2.2 — 2026-11-28

- The panel representation is now a single 26 px row (`$17.42  24%  [bar]`). The previous compact
  block was 64 px tall and was clipped away in a 30 px panel, so the widget looked missing.

## 1.2.1 — 2026-11-28

- Popup order now follows the way the numbers are read: **balance**, then **this session**, then the
  **peak window badge**, then the context bar, then all time.
- The peak badge is **red during peak hours and green off-peak**, instead of sharing the amber accent.

## 1.2.0 — 2026-11-28

- **New layout, ordered by importance**: the balance is the first and largest number, followed by the
  context bar, this session, all time, and the price window.
- **Percent of balance used**: the session block shows its share of the remaining balance, and the
  all-time block shows its share of everything that has passed through (spent + left).
- **Colour**: five palettes (aurora, sunset, violet, ocean, mono) plus hex fields for accent, session
  and all-time; each number is colour-coded and the peak window gets a tinted badge.
- **Four text sizes** instead of three — labels, body, title, big numbers — so the hierarchy is
  explicit rather than implied.
- Balance line is marked `live` when it comes from the platform account endpoint.

## 1.1.1 — 2026-11-28

- **Live balance**: the collector calls the platform's account endpoint (no token cost) and shows
  the real topped-up balance. The popup marks it `live`; when no valid key is present it says
  `copied` and keeps showing the value from `state/pricing.json`.

## 1.1.0 — 2026-11-28

- **Settings page**: choose which lines the popup shows (context bar, tokens left, this session, all time, API requests, balance, peak status) and set the title / value / label text sizes in pixels.
- **Refresh interval** is configurable (5–600 s) instead of a fixed 30 s.
- **All-time API requests** shown in the popup, counted from the same session records.

## 1.0.1 — 2026-11-24

The widget was reporting tokens and money that did not match the dashboard.
Every total was inflated, and the all-time cost halved itself for six hours a
day. Measured against `platform.deepseek.com/usage` (30 days):
3,548 requests · 1,296,589,707 tokens · $5.47, where 1.0.0 read 2.66B tokens
and $3.92.

### Bug Fixes

- **Usage was counted twice.** Each `assistant/message` record stores the step's
  tokens both as the aggregated `data.usage` and as the raw stream chunk
  `data.stream[].chunk.usage`. The collector scanned the text with a regex, so
  calls and tokens came out exactly 2×. It now parses records and reads
  `data.usage` once.
- **Imported session copies were counted as separate sessions.**
  `dsh-chat-import` writes `import-session-…` and `import-import-session-…`
  next to the original, so one session could be added three times. One file per
  session id is used now, preferring the canonical (non-`import-`) directory.
- **The off-peak multiplier was applied to history.** All-time cost read $7.85
  between 00:30–16:30 UTC and $3.93 between 16:30–00:30 UTC for the same data,
  because the *current* discount was multiplied into the total. Totals are full
  rate now; the off-peak window only drives the status line.
- **Stale per-file cache.** The scan cache is versioned, so sums written by 1.0.0
  are not reused after upgrading.
- `balanceUsd: null` hides the balance line instead of rendering `$0.00`.

### Changes

- Flash price row recalibrated from the dashboard: $5.47 for 1,300.36M tokens
  (1,293.96M of them cache reads). The hit:miss:output ratio stays 1:10:15 and
  only the hit rate is fitted, so the estimate follows the official ratio when
  the token mix changes. README marks the row as calibrated, not official.
- README documents the three traps above under Limits.
- Releases are built by CI: tagging `v*` attaches `token-budget-<version>.zip`
  containing `src/` and `README.md`.

### Install

```sh
unzip token-budget-1.0.1.zip -d token-budget
cd token-budget && ./src/install.sh
```

## 1.0.0 — 2026-11-23

Shows DeepSeek Harness usage on the desktop: context fill, tokens left, per-session
and all-time cost with a peak/off-peak indicator.

### Added
- Context-window bar with 10% warnings
- Per-session and all-time cost, model-aware pricing table
- Off-peak window (16:30–00:30 UTC) and balance display
- `install.sh` for Plasma 6; refresh via `collect.mjs`

### Install
```sh
unzip token-budget-1.0.0.zip -d token-budget
cd token-budget && ./src/install.sh
```

### Notes
- Costs are estimates from token counts, not an invoice.
- Requires Node (the widget shells out to `src/collect.mjs`).
- Flash price rows were inferred from usage totals; replace with official rates.

## Changes
- Balance lookup order is environment → secrets file → widget setting, so an existing key keeps
  working and a key typed into the widget needs no restart of anything else.

## Changes
- Panel row grown to 30 px with a larger balance so it stays readable next to the system tray.

## Changes
- Popup header reads **DSH Usage**, balance is labelled "left", and the session section is
  "CURRENT SESH" — the wording the widget is meant to use.
- QML is split into small named components (SectionTitle, BigMoney, Meta, Divider, ProgressRow,
  PeakBadge) instead of repeating label properties inline.

## Bug Fixes
- Section numbering in the QML comments no longer repeats `3`.

## Changes
- The context bar is a plain rectangle instead of a themed ProgressBar, so its colour follows the
  accent and the 70% / 90% thresholds instead of the Plasma theme.
- README now documents the settings, the visual hierarchy and what "percent of balance" means.

## Bug Fixes
- Hiding a section no longer leaves a stray separator behind.

## Changes
- The key is read from `DEEPSEEK_API_KEY` or `~/.dsh/secrets/deepseek.key` (mode 600) and is never
  logged, cached or written into the repository. The balance response is cached for 5 minutes.

## Changes
- The session block is split across two lines (cost, then cache-hit / cache-miss), so a long session line is no longer elided to `569…`.
- Token totals now carry an explicit **calibration** factor (1.0125 in `state/pricing.json`) so the estimate matches the platform's "Total cost" instead of drifting a percent low.
- Balance updated to the dashboard value ($17.67) and labelled as copied, since no API key is stored on this machine.

## Bug Fixes
- The popup no longer elides the session line; it wraps instead.
- Hidden lines no longer leave empty gaps in the popup.

