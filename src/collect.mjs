// Token usage for DeepSeek Harness, modelled on platform.deepseek.com/usage.
//
// - context fill for the session you are in now (totalTokens / contextWindow)
// - cumulative tokens across every session: cache-hit input, cache-miss input,
//   output, and an estimated cost from state/pricing.json
//
// Prints one JSON object on stdout (the Plasma widget reads that) and mirrors
// it to state/token-state.json. Per-file sums are cached by mtime+size so the
// 30s refresh does not re-decompress unchanged sessions.
import fs from "node:fs";
import path from "node:path";
import zlib from "node:zlib";
import { execFileSync } from "node:child_process";
import { fileURLToPath } from "node:url";

const HERE = path.dirname(fileURLToPath(import.meta.url));
const ROOT = path.resolve(HERE, "..");
const STATE = path.join(ROOT, "state", "token-state.json");
const CACHE = path.join(ROOT, "state", "sessions-cache.json");
const PRICING = path.join(ROOT, "state", "pricing.json");
const DSH_HOME = process.env.DSH_HOME || path.join(process.env.HOME || "", ".dsh");
const DEFAULT_WINDOW = 1_048_576;

const DEFAULT_PRICING = {
  note: "USD per million tokens per model (platform.deepseek.com/pricing). Edit freely.",
  // Per-model pricing. Key = the model id found in the session log.
  models: {
    // Flash tier — inferred from the dashboard (962M tokens ≈ $3.80), i.e. a
    // tenth of the chat rates. Replace with the official numbers when known.
    "deepseek-v4-flash": { inputCacheHitPerM: 0.0028, inputCacheMissPerM: 0.028, outputPerM: 0.042 },
    "deepseek-flash": { inputCacheHitPerM: 0.0028, inputCacheMissPerM: 0.028, outputPerM: 0.042 },
    default: { inputCacheHitPerM: 0.028, inputCacheMissPerM: 0.28, outputPerM: 0.42 },
  },
  // Shown as "balance" in the widget; set to what platform.deepseek.com reports.
  balanceUsd: 6.19,
  windowDays: 30,
  // DeepSeek discounts off-peak usage; window below is UTC.
  offPeakDiscount: 0.5,
  offPeakStartUtc: "16:30",
  offPeakEndUtc: "00:30",
};

/** True while DeepSeek's off-peak discount is active (UTC window). */
function isOffPeak(now = new Date()) {
  const mins = now.getUTCHours() * 60 + now.getUTCMinutes();
  const [sh, sm] = String(DEFAULT_PRICING.offPeakStartUtc).split(":").map(Number);
  const [eh, em] = String(DEFAULT_PRICING.offPeakEndUtc).split(":").map(Number);
  const start = sh * 60 + sm;
  const end = eh * 60 + em;
  // Window wraps midnight.
  return start > end ? mins >= start || mins < end : mins >= start && mins < end;
}

function readJson(file, fallback) {
  try {
    return JSON.parse(fs.readFileSync(file, "utf8"));
  } catch {
    return fallback;
  }
}

function sessions() {
  const root = path.join(DSH_HOME, "sessions");
  const files = [];
  const walk = (dir, depth) => {
    if (depth > 5) return;
    let entries;
    try {
      entries = fs.readdirSync(dir, { withFileTypes: true });
    } catch {
      return;
    }
    for (const e of entries) {
      const p = path.join(dir, e.name);
      if (e.isDirectory()) walk(p, depth + 1);
      else if (e.name === "session.v4.jsonl.zstd") {
        try {
          const st = fs.statSync(p);
          files.push({ path: p, mtimeMs: st.mtimeMs, size: st.size });
        } catch {
          /* vanished mid-scan */
        }
      }
    }
  };
  walk(root, 0);
  files.sort((a, b) => a.mtimeMs - b.mtimeMs);
  return files;
}

function readText(file) {
  const buf = fs.readFileSync(file);
  try {
    return zlib.zstdDecompressSync(buf).toString("utf8");
  } catch {
    return execFileSync("zstd", ["-dc", file], { encoding: "utf8", maxBuffer: 96 * 1024 * 1024 });
  }
}

const USAGE_RE =
  /"usage":\{"inputTokens":(\d+),"outputTokens":(\d+),"cacheReadTokens":(\d+),"cacheWriteTokens":(\d+),"totalTokens":(\d+)\}/g;

function scanText(text) {
  const sums = { input: 0, output: 0, cacheRead: 0, cacheWrite: 0, calls: 0, lastTotal: null };
  let m;
  USAGE_RE.lastIndex = 0;
  while ((m = USAGE_RE.exec(text))) {
    sums.input += Number(m[1]);
    sums.output += Number(m[2]);
    sums.cacheRead += Number(m[3]);
    sums.cacheWrite += Number(m[4]);
    sums.lastTotal = Number(m[5]);
    sums.calls++;
  }
  let window = null;
  const winRe = /"contextWindow":(\d+)/g;
  while ((m = winRe.exec(text))) window = Number(m[1]);
  const idm = /"id":"(session-[0-9a-f-]+)"/.exec(text);
  // Last model mentioned in the session — used to pick that model's price row.
  let model = null;
  const modelRe = /"model":"([^"]+)"/g;
  while ((m = modelRe.exec(text))) model = m[1];
  return { ...sums, window, sessionId: idm ? idm[1] : null, model };
}

function fmt(n) {
  if (n == null || !Number.isFinite(n)) return "—";
  if (n >= 1e9) return (n / 1e9).toFixed(2) + "B";
  if (n >= 1e6) return (n / 1e6).toFixed(2) + "M";
  if (n >= 1e3) return (n / 1e3).toFixed(1) + "k";
  return String(Math.round(n));
}

function money(x) {
  if (!Number.isFinite(x)) return "—";
  if (x < 0.01) return "<$0.01";
  return "$" + x.toFixed(2);
}

function notify(title, body) {
  try {
    execFileSync("notify-send", ["-a", "Token budget", "-u", "normal", title, body], { timeout: 3000 });
  } catch {
    /* no notification daemon; state still updates */
  }
}

// ------------------------------------------------------------------ collect
const cache = readJson(CACHE, {});
const pricing = { ...DEFAULT_PRICING, ...readJson(PRICING, {}) };
pricing.models = { ...DEFAULT_PRICING.models, ...(pricing.models || {}) };
// Legacy flat keys still win for the default entry.
if (pricing.inputCacheHitPerM !== undefined) {
  pricing.models.default = {
    inputCacheHitPerM: pricing.inputCacheHitPerM,
    inputCacheMissPerM: pricing.inputCacheMissPerM,
    outputPerM: pricing.outputPerM,
  };
}
/** Price table for a model id, falling back to `default`. */
function priceFor(model) {
  return pricing.models[model] || pricing.models.default;
}
if (!fs.existsSync(PRICING)) {
  try {
    fs.mkdirSync(path.dirname(PRICING), { recursive: true });
    fs.writeFileSync(PRICING, JSON.stringify(DEFAULT_PRICING, null, 2));
  } catch {
    /* non-fatal */
  }
}

const files = sessions();
const nextCache = {};
const totals = { input: 0, output: 0, cacheRead: 0, cacheWrite: 0, calls: 0, sessions: 0 };
let current = null;

for (const f of files) {
  const key = `${f.mtimeMs}:${f.size}`;
  const hit = cache[f.path]?.key === key ? cache[f.path] : null;
  let sums;
  if (hit) {
    sums = hit;
  } else {
    try {
      sums = { key, ...scanText(readText(f.path)) };
    } catch (err) {
      sums = { key, error: String(err?.message || err), input: 0, output: 0, cacheRead: 0, cacheWrite: 0, calls: 0 };
    }
  }
  nextCache[f.path] = sums;

  if (sums.calls > 0) {
    totals.input += sums.input;
    totals.output += sums.output;
    totals.cacheRead += sums.cacheRead;
    totals.cacheWrite += sums.cacheWrite;
    totals.calls += sums.calls;
    totals.sessions++;
  }
  // newest file with usage = the session you are in
  if (sums.calls > 0) current = { ...sums, path: f.path, mtimeMs: f.mtimeMs };
}

try {
  fs.writeFileSync(CACHE, JSON.stringify(nextCache));
} catch {
  /* non-fatal */
}

const out = {
  ok: false,
  at: Date.now(),
  pricing,
  balanceUsd: pricing.balanceUsd,
  windowDays: pricing.windowDays,
};

const defaultPrice = priceFor(current?.model);
const cost =
  (totals.cacheRead / 1e6) * defaultPrice.inputCacheHitPerM +
  (totals.input / 1e6) * defaultPrice.inputCacheMissPerM +
  (totals.output / 1e6) * defaultPrice.outputPerM;

const offPeak = isOffPeak();
const discount = offPeak ? (pricing.offPeakDiscount ?? 0.5) : 1;

Object.assign(out, {
  ok: !!current,
  peak: { offPeak, discount, startUtc: DEFAULT_PRICING.offPeakStartUtc, endUtc: DEFAULT_PRICING.offPeakEndUtc },
  totals: {
    ...totals,
    totalTokens: totals.input + totals.output + totals.cacheRead,
    costUsd: cost,
    costLabel: money(cost),
    costNowUsd: cost * discount,
    costNowLabel: money(cost * discount),
    fullPriceLabel: money(cost),
    inLabel: fmt(totals.input),
    cacheLabel: fmt(totals.cacheRead),
    outLabel: fmt(totals.output),
    totalLabel: fmt(totals.input + totals.output + totals.cacheRead),
  },
});

if (current) {
  const window = current.window || DEFAULT_WINDOW;
  const used = current.lastTotal ?? 0;
  const pct = Math.min(100, (used / window) * 100);
  const remaining = Math.max(0, window - used);
  const step = Math.floor(pct / 10);
  const prev = readJson(STATE, {});
  const sameSession = prev.sessionId === current.sessionId;
  const lastStep = sameSession && Number.isFinite(prev.lastWarnStep) ? prev.lastWarnStep : 0;
  const details = { hit: fmt(current.cacheRead), miss: fmt(current.input), out: fmt(current.output) };

  Object.assign(out, {
    sessionId: current.sessionId,
    usage: used,
    window,
    pct: Number(pct.toFixed(1)),
    remaining,
    lastWarnStep: step,
    label: `${Math.round(pct)}% used`,
    contextLabel: `${fmt(used)} / ${fmt(window)}`,
    remainingLabel: `${fmt(remaining)} left`,
    sessionLine: `${details.hit} hit · ${details.miss} miss · ${details.out} out`,
    sessionCostUsd:
      (current.cacheRead / 1e6) * priceFor(current.model).inputCacheHitPerM * discount +
      (current.input / 1e6) * priceFor(current.model).inputCacheMissPerM * discount +
      (current.output / 1e6) * priceFor(current.model).outputPerM * discount,
    sessionCostLabel: money(
      (current.cacheRead / 1e6) * priceFor(current.model).inputCacheHitPerM * discount +
      (current.input / 1e6) * priceFor(current.model).inputCacheMissPerM * discount +
      (current.output / 1e6) * priceFor(current.model).outputPerM * discount,
    ),
  });

  if (step > lastStep) {
    const p = step * 10;
    notify(
      `Token budget ${p}%`,
      `${Math.round(pct)}% used · ${fmt(remaining)} left · ${money(cost * discount)}${offPeak ? " (off-peak)" : " (peak)"}`,
    );
    out.warnedAt = Date.now();
    out.warnPct = p;
  }
}

try {
  fs.mkdirSync(path.dirname(STATE), { recursive: true });
  fs.writeFileSync(STATE, JSON.stringify(out));
} catch {
  /* non-fatal */
}

process.stdout.write(JSON.stringify(out));
