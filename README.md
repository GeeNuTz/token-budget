# Token Budget — Plasma widget

<img src="docs/screenshots/widget.png" alt="Token Budget widget showing context usage, session cost, all-time cost, remaining balance and off-peak status" width="420">

Plasma 6 widget showing DeepSeek Harness usage: context window fill, tokens left,
per-session and all-time cost, remaining API balance, and a peak/off-peak indicator.

## Settings

Right-click the widget -> Configure, and pick what the popup shows:

| option | effect |
|---|---|
| Context bar and percentage | the progress bar and "N% of context used" |
| Tokens left / context size | "333.9k tokens left · 697k / 1.05M" |
| This session | session cost, then cache-hit / cache-miss tokens |
| All time | total cost and total tokens |
| All-time API requests | the request count from the same session records |
| Balance | topped-up balance (copied from the dashboard; no API key is stored) |
| Peak / off-peak price status | the UTC discount window |

Text sizes: **title**, **value** and **label**, each in pixels, plus the refresh interval in
seconds (5–600). Defaults are 15 / 12 / 9 and 30 s.

## Install

From a checkout:

```sh
./src/install.sh
# then: right-click desktop → Add Widgets → "Token Budget"
```

Or take `token-budget-<version>.zip` from
[Releases](https://github.com/GeeNuTz/token-budget/releases), unzip it and run `./src/install.sh`.

Requires Plasma 6 and Node (the widget runs `src/collect.mjs` to read session data).

## What it reads

- `~/.dsh/sessions/**` — token counts per session (zstd-compressed session logs)
- `state/pricing.json` — per-model prices and your balance; edit it to match
  <https://platform.deepseek.com/pricing>

## Configuration

`state/pricing.json`:

```json
{
  "models": {
    "deepseek-v4-flash": { "inputCacheHitPerM": 0.004, "inputCacheMissPerM": 0.04, "outputPerM": 0.06 },
    "default": { "inputCacheHitPerM": 0.028, "inputCacheMissPerM": 0.28, "outputPerM": 0.42 }
  },
  "balanceUsd": 4.52,
  "windowDays": 30
}
```

`balanceUsd` is manual — nothing on disk knows your top-up balance, so copy it from the
dashboard. Set it to `null` to hide the line. Off-peak discount and window live there too.

## Limits

- Costs are an estimate from token counts, not your invoice.
- The flash rows are **calibrated**, not official: on 2026-11-24 the dashboard reported
  $5.47 for 1,300.36M tokens (1,293.96M of them cache reads); the collector reproduces
  $5.49 for the same volume. The hit:miss:output ratio is kept at 1:10:15 and only the
  hit rate is fitted, so a change in token mix moves the estimate along the official
  ratio. If DeepSeek reprices, recalibrate the same way.
- Totals count each `assistant/message` record once. A session log stores the step's
  usage twice (aggregated `data.usage` plus the raw stream chunk), so a naive text scan
  doubles every number.
- Imported session copies (`import-session-…`, `import-import-session-…`) are skipped in
  favour of the canonical directory, so one session is never counted three times.
- Off-peak only describes the rate in force *now*; it is not multiplied into the totals.
