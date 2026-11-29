# Token Budget — Plasma widget

<img src="docs/screenshots/widget.png" alt="DSH Usage popup: balance at the top, current session cost and its share of the balance, the peak-hours badge, context bar, and all-time spend" width="320">

Plasma 6 widget showing DeepSeek Harness usage: context window fill, tokens left,
per-session and all-time cost, remaining API balance, and a peak/off-peak indicator.

## Panel vs popup

In the panel the widget is one thin row: balance, context percentage, mini bar. Click it for the full
popup described below.

## Settings

Right-click the widget -> Configure. The dialog is grouped the same way the widget reads:

| section | contents |
|---|---|
| Display Options | balance, current sesh, peak window, context, tokens, all time, requests, percent of balance |
| Sizes | one-click Small / Medium / Large presets, plus labels / body / title / big numbers in pixels (6-40); defaults 11 / 14 / 20 / 30 |
| Theme | follow the Plasma colour scheme instead of the palette |
| API key | DeepSeek key for the live balance (password field; stored in the widget config). Environment `DEEPSEEK_API_KEY` and `~/.dsh/secrets/deepseek.key` also work |
| Palette | five presets — Aurora, Sunset, Violet, Ocean, Mono |
| Status Colours | accent, session and all-time: a clickable colour chip, the hex value, and a field to type one |
| Update | refresh interval, 5-600 s |

## Panel vs popup

In the panel the widget is one thin row: balance, context percentage, mini bar. Click it for the full
popup described below.

## Settings

Right-click the widget -> Configure.

| group | options |
|---|---|
| Show | balance (top), context bar, tokens left, this session, all time, API requests, peak window, percent of balance used |
| Text sizes | labels / body / title / big numbers, in pixels (defaults 9 / 12 / 17 / 20) |
| Colours | five palettes (aurora, sunset, violet, ocean, mono) or a hex value for accent, session and all-time |
| Refresh | 5-600 s, default 30 |

## Layout

The popup reads top to bottom as one hierarchy:

```
DeepSeek usage                                   live
$17.42                        <- balance, largest number
balance · USD
THIS SESSION
$1.99  11.4% of balance
466.8M hit · 2.03M miss
[ peak  full price until 16:30 UTC ]   <- red badge; green off-peak
[========-------------------------]  24% context used   333.9k left
697.0M / 1.05M tokens
ALL TIME
$7.54  30.2% of spend
1.77B tokens · 4464 requests
```

Percent of balance: session spend against the balance left; all-time spend against everything that
has passed through (spent + left).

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

## Credits & thanks

- **KDE Plasma 6 / Qt** — the widget runtime and the panel/popup APIs
- **DeepSeek Harness (DSH)** — the session logs this widget reads, in a format that can be parsed
  without hooking the running client
- **DeepSeek platform pricing** — the reference for per-model prices and balance
  ([pricing](https://platform.deepseek.com/pricing))

Thanks to the Plasma developers for a widget API that survives version bumps, and to DSH for keeping
sessions as plain (zstd-compressed) files instead of an opaque database.

## License

MIT — see [`LICENSE`](LICENSE).

## Changelog

Every release is listed in [`CHANGELOG.md`](CHANGELOG.md), mirrored from the release notes.
