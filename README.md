# 📦 Token Budget — Plasma widget

<img src="docs/screenshots/widget.png" alt="Token Budget popup: balance, current session cost and its share of the balance, the peak-hours badge, the context bar and all-time spend" width="320">

> A Plasma 6 widget that answers one question at a glance: how much of my DeepSeek Harness budget is left, and what
> is this session costing. Context fill, session and all-time spend, live API balance, peak/off-peak state.

## 🚀 Key Features

- **Two levels of detail:** one thin panel row (balance, context %, mini bar) and a full popup on click.
- **Live balance** from the DeepSeek API, labelled `live`, `as of HH:MM UTC` (cached) or `baseline` — it never
  presents a stale number as current.
- **Session vs all-time cost**, each priced per model, not with one global price row.
- **Context protection:** a notification every 10 %, per session.
- **Peak/off-peak badge** derived from DeepSeek's UTC discount window, shown in local time.
- **One collector, two consumers:** the widget and a systemd timer run the same `bin/collect.sh`.

## 🛠️ Architecture & Tech Stack

| Component | Technology | Purpose |
| :--- | :--- | :--- |
| Widget UI | QML / Plasma 6 | panel row, popup, settings dialog |
| Collector | Node.js (`src/collect.mjs`) | reads zstd session logs, prices tokens, fetches balance |
| State | `state/token-state.json`, `state/sessions-cache.json` | what the UI reads; per-file cache by mtime+size |
| Pricing | `state/pricing.json` | per-model prices, calibration factor, balance baseline |
| Scheduling | systemd user timer (`token-budget-refresh.timer`) | refreshes state every minute without the widget being open |

## ⚙️ Quick Start & Installation

```bash
# from a checkout
git clone https://github.com/GeeNuTz/token-budget.git
cd token-budget

# install the plasmoid + the refresh timer
./src/install.sh

# then: right-click desktop → Add Widgets → "Token Budget"
```

Or take `token-budget-<version>.zip` from [Releases](https://github.com/GeeNuTz/token-budget/releases), unzip it and
run `./src/install.sh`.

Requires Plasma 6 and Node (linuxbrew's node is what `bin/collect.sh` execs by absolute path — systemd does not
inherit your shell `PATH`, which is why the timer once died with status 127).

## Panel vs popup

In the panel the widget is one thin row: balance, context percentage, mini bar. Click it for the full popup.

## Settings

Right-click the widget → Configure. The dialog is grouped the way the widget reads:

| Section | Contents |
| :--- | :--- |
| Display Options | balance, current session, peak window, context, tokens, all-time, requests, percent of balance |
| Sizes | Small / Medium / Large presets, plus label / body / title / big-number sizes in pixels (6–40; defaults 11 / 14 / 20 / 30) |
| Theme | follow the Plasma colour scheme instead of the palette |
| API key | DeepSeek key for the live balance (password field). `DEEPSEEK_API_KEY` and `~/.dsh/secrets/deepseek.key` also work |
| Palette | five presets — Aurora, Sunset, Violet, Ocean, Mono |
| Status Colours | accent, session, all-time: colour chip, hex value, free-text field |
| Update | refresh interval, 5–600 s |

## Layout

The popup reads top to bottom as one hierarchy:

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

Percent of balance: session spend against the balance left; all-time spend against everything that has passed
through (spent + left).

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
succeeded. Set it to `null` to hide the line. `calibration` scales the computed total to the platform's own
30-day total — the value in the file was fitted on 8,156 requests / 3,327,371,104 tokens / $14.32.

## Limits

- Costs are an estimate from token counts, not your invoice.
- Totals count each `assistant/message` record once. A session log stores the step's usage twice (aggregated
  `data.usage` plus the raw stream chunk), so a naive text scan doubles every number.
- Imported session copies (`import-session-…`, `import-import-session-…`) are skipped in favour of the canonical
  directory, so one session is never counted three times.
- Off-peak only describes the rate in force *now*; it is not multiplied into the totals.
- Request count is a **step** count, not HTTP requests: 7,950 steps vs the platform's 8,156 requests is expected.

## Credits

See [CREDITS.md](CREDITS.md) — KDE Plasma, DeepSeek Harness and DeepSeek's pricing data.

## License

MIT — see [`LICENSE`](LICENSE).

## Changelog

Every release is listed in [`CHANGELOG.md`](CHANGELOG.md).
