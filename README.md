# Token Budget — Plasma widget

<img src="docs/screenshots/widget.png" alt="Token Budget widget showing context usage, session cost, all-time cost, remaining balance and off-peak status" width="420">

Plasma 6 widget showing DeepSeek Harness usage: context window fill, tokens left,
per-session and all-time cost, remaining API balance, and a peak/off-peak indicator.

## Install

```sh
./src/install.sh
# then: right-click desktop → Add Widgets → "Token Budget"
```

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
    "deepseek-v4-flash": { "inputCacheHitPerM": 0.0028, "inputCacheMissPerM": 0.028, "outputPerM": 0.042 },
    "default": { "inputCacheHitPerM": 0.028, "inputCacheMissPerM": 0.28, "outputPerM": 0.42 }
  },
  "balanceUsd": 6.19,
  "windowDays": 30
}
```

Off-peak discount and window are configurable there too.

## Limits

- Costs are an estimate from token counts, not your invoice.
- The flash price rows were inferred from usage totals; replace them with official numbers.
