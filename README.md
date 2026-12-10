# 📦 Token Budget — Plasma widget

<img src="docs/screenshots/widget.png" alt="Token Budget popup: balance, session cost and its share, peak-hours badge, context bar, all-time spend" width="320">

> A Plasma 6 widget that answers one question at a glance: **how much of my DeepSeek Harness budget is left, and what
> is this session costing.** Context fill, session and all-time spend, live API balance, peak/off-peak state — one
> thin row in the panel, full detail on click.

## 🚀 Key Features

- **Two levels of detail:** a thin panel row (balance, context %, mini bar) and a full popup on click.
- **Live balance** from the DeepSeek API, labelled `live`, `as of HH:MM UTC` (cached) or `baseline` — it never
  presents a stale number as current.
- **Session vs all-time cost**, priced **per model**, not with one global price row.
- **Context protection:** a desktop notification at every 10 % step, tracked per session.
- **Peak/off-peak badge** derived from DeepSeek's UTC discount window and shown in local time.
- **One collector, two consumers:** the widget and a systemd user timer both run `bin/collect.sh`, so the numbers stay
  fresh even when the widget is not on screen.

## 🖼️ Screenshots

| Popup | Panel |
| :--- | :--- |
| <img src="docs/screenshots/widget.png" width="260" alt="Full popup"> | one thin row: balance · context % · mini bar |

The popup, top to bottom, is a single hierarchy:

```
DeepSeek usage                                   live
$10.46                        <- balance, largest number
balance · USD
THIS SESSION
$4.64  26.2% of balance
1.11B hit · 3.07M miss
[ peak  full price until 16:30 UTC ]   <- red badge; green off-peak
[========-------------------------]  46% context used   564.6k left
697.0M / 1.05M tokens
LAST 30 DAYS
$14.49  45.1% of spend
3.36B tokens · 8027 steps
```

## 🛠️ Architecture & Tech Stack

| Component | Technology | Purpose |
| :--- | :--- | :--- |
| Widget UI | QML / Plasma 6 (KDE Frameworks) | panel row, popup, settings dialog |
| Collector | Node.js (`src/collect.mjs`) | reads zstd session logs, prices tokens, fetches the balance |
| State | `state/token-state.json`, `state/sessions-cache.json` | what the UI reads; per-file cache by mtime+size |
| Pricing | `state/pricing.json` | per-model prices, calibration factor, balance baseline |
| Scheduling | systemd user timer (`token-budget-refresh.timer`) | refreshes state every minute, independent of the widget |

## ⚙️ Quick Start & Installation

### Linux — KDE Plasma 6

```bash
# from source
git clone https://github.com/GeeNuTz/token-budget.git
cd token-budget
./src/install.sh                 # plasmoid + refresh timer

# then: right-click desktop → Add Widgets → "Token Budget"
```

```bash
# from a release zip
wget https://github.com/GeeNuTz/token-budget/releases/latest/download/token-budget-<version>.zip
unzip token-budget-<version>.zip -d token-budget
cd token-budget && ./src/install.sh
```

Distribution notes:

| System | Note |
| :--- | :--- |
| **Bazzite / Fedora Atomic** | same commands; `install.sh` writes only to `~/.local/share/plasma/plasmoids` and `~/.config/systemd/user`, never to the immutable root |
| **Arch / Manjaro** | needs `plasma6` + `nodejs`; `install.sh` uses `kpackagetool6` |
| **Debian / Ubuntu** | needs `plasma-workspace` (Plasma 6) + `nodejs` ≥ 20 |
| **SteamOS** | works in Desktop Mode; the timer is a user unit, so it survives sleep |

Requirements: Plasma 6, Node.js, and a DeepSeek key for the live balance.

## Panel vs popup

In the panel the widget is one thin row: balance, context percentage, mini bar. Click it for the full popup.

## ⚙️ Settings

Right-click the widget → **Configure**. The dialog is a three-section preferences window — **General**,
**Colours**, **About** — with the labels on the right of each control, colour rows that show the swatch and the hex
value, and a **Restore Defaults** button. Every option is a real key in the widget's KConfig
(`contents/config/main.xml`), so it can also be scripted with `kwriteconfig6`/`kreadconfig6`.

### General → Display Options

| Setting | Key | Default | What it does |
| :--- | :--- | :--- | :--- |
| Balance — how much is left (top, biggest) | `showBalance` | on | the big balance number at the top of the popup |
| Current sesh — cost until now | `showSession` | on | session cost block |
| Peak window — red at peak, green off-peak | `showPeak` | on | the badge line |
| Context bar and percentage | `showContext` | on | the progress bar |
| Tokens left / context size | `showTokens` | on | `697.0M / 1.05M tokens` line |
| All time — cost, tokens | `showAllTime` | on | the all-time block |
| All-time API requests | `showRequests` | on | request count inside the all-time line |
| Percent of balance used | `showPercent` | on | `26.2% of balance` |

### General → Sizes

| Setting | Key | Default | Range |
| :--- | :--- | :--- | :--- |
| Labels | `smallSize` | 11 px | 6–40 |
| Body | `bodySize` | 14 px | 6–40 |
| Titles | `titleSize` | 20 px | 6–40 |
| Big numbers | `bigSize` | 30 px | 6–40 |

Presets: **Small** (9 / 12 / 17 / 24) · **Medium** (11 / 14 / 20 / 30) · **Large** (13 / 16 / 24 / 36).

### Colours → Palette and theme

| Setting | Key | Default | Values |
| :--- | :--- | :--- | :--- |
| Palette | `theme` | `dark` | `dark` · `light` · `aetheris` · `comfy` · `sapphire` · `custom` |
| Follow the Plasma colour scheme | `useThemeColor` | off | when on, accent/session/all-time come from the active Plasma theme |
| Accent | `accentColor` | `#7aa2ff` | used when `theme = custom` |
| Session | `sessionColor` | `#52e0a4` | used when `theme = custom` |
| All time | `allTimeColor` | `#f2b134` | used when `theme = custom` |
| Model label | `modelName` | `flash` | the text shown next to the session line |

### About → API key

| Key | Default | What it does |
| :--- | :--- | :--- |
| `apiKey` | empty | used only for `GET /user/balance` (no token cost) |

Lookup order: `DEEPSEEK_API_KEY` → `~/.dsh/secrets/deepseek.key` → this widget field. Empty falls back to the last
real reading, then to `pricing.json:balanceUsd`.

### General → Update

| Setting | Key | Default | Range |
| :--- | :--- | :--- | :--- |
| Refresh interval | `refreshSeconds` | 30 s | 5–600 s |

The systemd timer runs the same collector every 60 s independently, so the panel stays fresh when the popup is closed.

## What it reads

- `~/.dsh/sessions/**` — token counts per session (zstd-compressed session logs)
- `state/pricing.json` — per-model prices, calibration, balance baseline

## Configuration

`state/pricing.json`:

```json
{
  "models": {
    "deepseek-v4-flash": { "inputCacheHitPerM": 0.004, "inputCacheMissPerM": 0.04, "outputPerM": 0.06 },
    "default": { "inputCacheHitPerM": 0.028, "inputCacheMissPerM": 0.28, "outputPerM": 0.42 }
  },
  "balanceUsd": 10.67,
  "windowDays": 30,
  "calibration": 1.0272
}
```

`balanceUsd` is the **baseline** you copy from the dashboard once; it is only used when no live reading has ever
succeeded. Set it to `null` to hide the line. `calibration` scales the computed total to the platform's own 30-day
total — the value in the file was fitted on 8,156 requests / 3,327,371,104 tokens / $14.32.

## Limits

- Costs are an estimate from token counts, not your invoice.
- Totals count each `assistant/message` record once. A session log stores the step's usage twice (aggregated
  `data.usage` plus the raw stream chunk), so a naive text scan doubles every number.
- Imported session copies (`import-session-…`, `import-import-session-…`) are skipped in favour of the canonical
  directory, so one session is never counted three times.
- Off-peak only describes the rate in force *now*; it is not multiplied into the totals.
- Request count is a **step** count, not HTTP requests: ≈7,950 steps vs the platform's 8,156 requests is expected.

## 🤝 Credits & Acknowledgments

- **[KDE Plasma 6 / Qt](https://kde.org/plasma-desktop/)** — KDE Community. Widget runtime, panel and popup APIs, and the
  configuration dialog framework. Used for every piece of UI in this project.
- **[DeepSeek Harness (DSH)](https://www.deepseek.com/)** — DeepSeek. Provides the session logs this widget reads; they are
  zstd-compressed JSONL, which makes offline analysis possible without hooking the running client.
- **[DeepSeek platform pricing](https://platform.deepseek.com/pricing)** — DeepSeek. Reference for per-model prices and the
  balance endpoint used for the live reading.
- **[zstd](https://github.com/facebook/zstd)** — Meta / zstd contributors. Decompression of the session logs.

Thanks to the Plasma developers for an API that survives version bumps, and to DSH for keeping sessions as plain files
instead of an opaque database.

## License

MIT — see [`LICENSE`](LICENSE).

## Changelog

Every release is listed in [`CHANGELOG.md`](CHANGELOG.md).
