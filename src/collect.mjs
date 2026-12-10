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
    // Flash tier — calibrated 2026-11-24 against platform.deepseek.com/usage:
    // 1,300.36M tokens (1,293.96M of them cache reads) billed $5.47. The ratio
    // hit:miss:output stays 1:10:15, so only the hit rate is fitted.
    "deepseek-v4-flash": { inputCacheHitPerM: 0.004, inputCacheMissPerM: 0.04, outputPerM: 0.06 },
    "deepseek-flash": { inputCacheHitPerM: 0.004, inputCacheMissPerM: 0.04, outputPerM: 0.06 },
    default: { inputCacheHitPerM: 0.028, inputCacheMissPerM: 0.28, outputPerM: 0.42 },
  },
  // Shown as "balance" in the widget. Manual: copy it from the dashboard.
  // null hides the line.
  balanceUsd: null,
  windowDays: 30,
  // DeepSeek discounts off-peak usage; window below is UTC.
  offPeakDiscount: 0.5,
  offPeakStartUtc: "16:30",
  offPeakEndUtc: "00:30",
};

/** "17:30" — a UTC window edge rendered in the user's own time zone. */
function localTime(utcHHMM, now = new Date()) {
  const [h, m] = String(utcHHMM).split(":").map(Number);
  if (!Number.isFinite(h) || !Number.isFinite(m)) return String(utcHHMM);
  const d = new Date(now);
  d.setUTCHours(h, m, 0, 0);
  return d.toLocaleTimeString([], { hour: "2-digit", minute: "2-digit", hour12: false });
}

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

// One `assistant/message` record carries the step's usage twice: once as
// `data.usage` and once as `data.stream[].chunk.usage` (the raw streamed
// chunk). Scanning the text for usage tuples counted both, which doubled every
// total. Parse records and read only the aggregated `data.usage`.
function scanText(text) {
  const sums = { input: 0, output: 0, cacheRead: 0, cacheWrite: 0, calls: 0, lastTotal: null };
  for (const line of text.split("\n")) {
    if (!line || !line.includes('"usage"')) continue;
    let rec;
    try {
      rec = JSON.parse(line);
    } catch {
      continue; /* truncated tail line */
    }
    const u = rec?.data?.usage;
    if (!u || u.inputTokens === undefined) continue;
    sums.input += u.inputTokens || 0;
    sums.output += u.outputTokens || 0;
    sums.cacheRead += u.cacheReadTokens || 0;
    sums.cacheWrite += u.cacheWriteTokens || 0;
    sums.lastTotal = u.totalTokens ?? sums.lastTotal;
    sums.calls++;
  }
  let m;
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


// ------------------------------------------------------------------ balance
// The platform's account endpoint: it reports balances and costs nothing to call
// (it is not the completions API). The key is read from the environment, else from
// ~/.dsh/secrets/deepseek.key. It is never logged and never written anywhere.
const BALANCE_CACHE = path.join(ROOT, "state", "balance-cache.json");
// The endpoint is free; a 5-minute cache made a 30-second widget show a stale balance.
const BALANCE_TTL_MS = 55 * 1000;

/**
 * Key lookup, in order: environment, the secrets file, then the widget's own
 * settings (a password field, kept in the user-only KConfig). Nothing is ever
 * printed or written back.
 */
function keyFromPlasmaConfig() {
  const file = path.join(process.env.HOME || "", ".config", "plasma-org.kde.plasma.desktop-appletsrc");
  try {
    const text = fs.readFileSync(file, "utf8");
    // The applet writes `apiKey=...` into its own Configuration group; take the
    // last one, which is the group the panel actually saves to.
    const hits = [...text.matchAll(/^apiKey=(.+)$/gm)].map((m) => m[1].trim());
    const key = hits.reverse().find((v) => v.length > 10);
    return key || null;
  } catch {
    // A failed fetch must not resurrect the number someone typed into pricing.json months ago.
    // The last real reading is still useful, as long as it is labelled with its age.
    return cached ? { ...cached, stale: true } : null;
  }
}

function apiKey() {
  if (process.env.DEEPSEEK_API_KEY) return process.env.DEEPSEEK_API_KEY.trim();
  try {
    const fromFile = fs.readFileSync(path.join(DSH_HOME, "secrets", "deepseek.key"), "utf8").trim();
    if (fromFile) return fromFile;
  } catch {
    /* fall through to the widget setting */
  }
  return keyFromPlasmaConfig();
}

function liveBalance() {
  const key = apiKey();
  if (!key) return null;

  const cached = readJson(BALANCE_CACHE, null);
  if (cached && Date.now() - cached.at < BALANCE_TTL_MS) return cached;
  // On a failed fetch keep the last real reading instead of the copied constant:
  // a stale-but-real balance beats a number that was typed in once.

  try {
    const raw = execFileSync("curl", ["-s", "-m", "12", "-H", `Authorization: Bearer ${key}`,
      "https://api.deepseek.com/user/balance"], { encoding: "utf8", timeout: 15000 });
    const d = JSON.parse(raw);
    const infos = Array.isArray(d.balance_infos) ? d.balance_infos : [];
    const pick = infos.find((b) => b.currency === "USD") || infos[0];
    if (!pick) return cached ? { ...cached, stale: true } : null;
    const out = {
      at: Date.now(),
      available: d.is_available === true,
      currency: pick.currency,
      total: Number(pick.total_balance),
      granted: Number(pick.granted_balance ?? 0),
      toppedUp: Number(pick.topped_up_balance ?? 0),
    };
    try { fs.mkdirSync(path.dirname(BALANCE_CACHE), { recursive: true }); fs.writeFileSync(BALANCE_CACHE, JSON.stringify(out)); } catch { /* non-fatal */ }
    return out;
  } catch {
    // Never turn a failed read into a plausible-looking number: keep the last real
    // balance and mark it stale, so the panel can say when it was read.
    return cached ? { ...cached, stale: true } : null;
  }
}

// ------------------------------------------------------------------ collect
const sessionsRoot = path.join(DSH_HOME, "sessions");
const files = sessions();

// `dsh-chat-import` writes copies of existing sessions next to the originals
// (`import-session-…`, `import-import-session-…`), so the same session can sit
// on disk two or three times. Keep one file per session id, preferring the
// directory that is not an import copy.
function sessionIdOf(p) {
  const m = /session-([0-9a-f-]{36})/.exec(p);
  return m ? m[1] : null;
}
const groups = new Map();
for (const f of files) {
  const id = sessionIdOf(f.path);
  const key = id ? "sid:" + id : f.path;
  if (!groups.has(key)) groups.set(key, []);
  groups.get(key).push(f);
}
const filesToScan = [];
for (const list of groups.values()) {
  const canonical = list.filter(
    (f) => !path.relative(sessionsRoot, path.dirname(f.path)).startsWith("import-"),
  );
  const pool = canonical.length ? canonical : list;
  filesToScan.push(pool.sort((a, b) => b.mtimeMs - a.mtimeMs)[0]);
}
filesToScan.sort((a, b) => a.mtimeMs - b.mtimeMs);

// Bumped when the scan semantics change, so old per-file sums are not reused.
const CACHE_VERSION = 2;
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

const nextCache = {};
// Two ledgers: the pricing window (what the platform shows, e.g. 30 days) and all time.
const totals = { input: 0, output: 0, cacheRead: 0, cacheWrite: 0, calls: 0, sessions: 0 };
const allTime = { input: 0, output: 0, cacheRead: 0, cacheWrite: 0, calls: 0, sessions: 0 };
const windowMs = Math.max(1, Number(pricing.windowDays) || 30) * 24 * 60 * 60 * 1000;
const windowStart = Date.now() - windowMs;
// per-model token buckets: a session that ran on a pro model must not be priced as flash
const byModel = {};
let current = null;

for (const f of filesToScan) {
  const key = `${f.mtimeMs}:${f.size}`;
  const hit = cache[f.path]?.key === key && cache[f.path]?.version === CACHE_VERSION ? cache[f.path] : null;
  let sums;
  if (hit) {
    sums = hit;
  } else {
    try {
      sums = { version: CACHE_VERSION, key, ...scanText(readText(f.path)) };
    } catch (err) {
      sums = {
        version: CACHE_VERSION,
        key,
        error: String(err?.message || err),
        input: 0,
        output: 0,
        cacheRead: 0,
        cacheWrite: 0,
        calls: 0,
      };
    }
  }
  nextCache[f.path] = sums;

  if (sums.calls > 0) {
    const inWindow = f.mtimeMs >= windowStart;
    const led = inWindow ? totals : null;
    allTime.input += sums.input; allTime.output += sums.output;
    allTime.cacheRead += sums.cacheRead; allTime.cacheWrite += sums.cacheWrite;
    allTime.calls += sums.calls; allTime.sessions++;
    if (led) {
      led.input += sums.input; led.output += sums.output;
      led.cacheRead += sums.cacheRead; led.cacheWrite += sums.cacheWrite;
      led.calls += sums.calls; led.sessions++;
    }
    const m = sums.model || 'unknown';
    if (inWindow) {
      byModel[m] = byModel[m] || { cacheRead: 0, input: 0, output: 0, calls: 0, sessions: 0 };
      byModel[m].cacheRead += sums.cacheRead;
      byModel[m].input += sums.input;
      byModel[m].output += sums.output;
      byModel[m].calls += sums.calls;
      byModel[m].sessions += 1;
    }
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
  ok: false,   // flipped to true once a balance or a session exists
  at: Date.now(),
  pricing,
  balanceUsd: pricing.balanceUsd,
  windowDays: pricing.windowDays,
};

const defaultPrice = priceFor(current?.model);

// Sum the per-model buckets with their own price rows. A v4-pro session must not be
// billed at flash rates (or the reverse) — that was a silent distortion.
const cost2 = Object.entries(byModel).reduce((sum, [model, b]) => {
  const pr = priceFor(model === 'unknown' ? null : model);
  return sum + (b.cacheRead / 1e6) * pr.inputCacheHitPerM
             + (b.input / 1e6) * pr.inputCacheMissPerM
             + (b.output / 1e6) * pr.outputPerM;
}, 0) * (pricing.calibration || 1);
// The off-peak window only describes the rate that applies *now*. It must not
// be multiplied into historical totals: doing that halved every past number
// for six hours a day, so the same widget read $7.85 at 16:00 UTC and $3.93 at
// 22:00 UTC. The totals below are full rate; `peak` drives the status line.
const offPeak = isOffPeak();
const discount = offPeak ? (pricing.offPeakDiscount ?? 0.5) : 1;

// Platform-vs-model calibration: platform.deepseek.com/usage bills a little more
// than our per-token model (cache writes, rounding). The factor is explicit in
// pricing.json so nobody has to guess why the two differ.
const calibration = Number(pricing.calibration ?? 1);   // applied in the per-model sum above

const hasKey = Boolean(apiKey());
const live = liveBalance();
const BASELINE_USD = Number(pricing.balanceUsd ?? 0) || 0;
if (live && Number.isFinite(live.total)) {
  out.balanceUsd = live.total;
  out.balanceCurrency = live.currency;
  out.balanceLive = true;
  out.balanceAvailable = live.available;
  out.balanceToppedUp = live.toppedUp;
  out.balanceSource = live.stale ? 'cached' : 'live';
  out.balanceAt = new Date(live.at).toISOString();
  out.balanceStale = Boolean(live.stale);
  out.balanceBaselineUsd = BASELINE_USD || null;
  out.spentSinceBaselineUsd = BASELINE_USD > 0 ? Math.max(0, BASELINE_USD - live.total) : null;
} else {
  out.balanceLive = false;
  out.balanceSource = 'baseline';
  out.balanceBaselineUsd = BASELINE_USD || null;
}
out.model = process.env.DSH_MODEL || current?.model || Object.keys(byModel)[0] || null;

// Local clock windows for the two price periods, computed from the UTC edges.
const localHM = (utcHHMM) => {
  const [h, m] = utcHHMM.split(":").map(Number);
  const d = new Date();
  d.setUTCHours(h, m, 0, 0);
  return d.toLocaleTimeString([], { hour: "2-digit", minute: "2-digit", hour12: false });
};
const peakSchedule = {
  offStart: localHM(DEFAULT_PRICING.offPeakStartUtc),
  offEnd: localHM(DEFAULT_PRICING.offPeakEndUtc),
  peakStart: localHM(DEFAULT_PRICING.offPeakEndUtc),
  peakEnd: localHM(DEFAULT_PRICING.offPeakStartUtc),
  zone: Intl.DateTimeFormat().resolvedOptions().timeZone,
};

Object.assign(out, {
  hasKey,
  ok: !!current || Boolean(out.balanceUsd),
  peakSchedule,
  peak: {
    offPeak,
    discount,
    startUtc: DEFAULT_PRICING.offPeakStartUtc,
    endUtc: DEFAULT_PRICING.offPeakEndUtc,
    // Same edges in local time: 16:30 UTC is 17:30 in Vienna, and showing UTC
    // makes the reader do the arithmetic every time.
    startLocal: localTime(DEFAULT_PRICING.offPeakStartUtc),
    endLocal: localTime(DEFAULT_PRICING.offPeakEndUtc),
    timeZone: Intl.DateTimeFormat().resolvedOptions().timeZone,
  },
  totals: {
    ...totals,
    totalTokens: totals.input + totals.output + totals.cacheRead,
    requests: totals.calls,
    costUsd: cost2,
    costLabel: money(cost2),
    // Kept for older widget builds that still ask for costNow*.
    costNowUsd: cost2,
    costNowLabel: money(cost2),
    fullPriceLabel: money(cost2),
    inLabel: fmt(totals.input),
    cacheLabel: fmt(totals.cacheRead),
    outLabel: fmt(totals.output),
    totalLabel: fmt(totals.input + totals.output + totals.cacheRead),
    windowDays: Number(pricing.windowDays) || 30,
    allTime: {
      ...allTime,
      totalTokens: allTime.input + allTime.output + allTime.cacheRead,
      totalLabel: fmt(allTime.input + allTime.output + allTime.cacheRead),
      calls: allTime.calls,
      sessions: allTime.sessions,
    },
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
    sessionCalls: current.calls || 0,
    sessionLine: `${details.hit} hit · ${details.miss} miss`,
    sessionCostUsd:
      (current.cacheRead / 1e6) * priceFor(current.model).inputCacheHitPerM +
      (current.input / 1e6) * priceFor(current.model).inputCacheMissPerM +
      (current.output / 1e6) * priceFor(current.model).outputPerM,
    sessionCostLabel: money(
      (current.cacheRead / 1e6) * priceFor(current.model).inputCacheHitPerM +
        (current.input / 1e6) * priceFor(current.model).inputCacheMissPerM +
        (current.output / 1e6) * priceFor(current.model).outputPerM,
    ),
  });

  if (step > lastStep) {
    const p = step * 10;
    notify(
      `Token budget ${p}%`,
      `${Math.round(pct)}% used · ${fmt(remaining)} left · ${money(cost2)}${offPeak ? " · off-peak now" : " · peak rate now"}`,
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
