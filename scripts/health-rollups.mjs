#!/usr/bin/env node
/**
 * health-rollups.mjs — deterministic reference implementation of Task Rollup / Role ROI
 * arithmetic (LLD-0004, R-4). Exact arithmetic only — no estimation, no hand-summing.
 *
 * This is the formula `project-health.md` §Task Rollup / §Role ROI describes; the rendering
 * skill (kbas-synthesize) MUST reproduce this arithmetic exactly (via a tool call, not prose)
 * rather than re-deriving its own version.
 *
 * Usage:
 *   node scripts/health-rollups.mjs --usage <path> --config <path>
 *   node scripts/health-rollups.mjs --self-test
 *
 * Exit 0 = ok (prints JSON to stdout, or self-test PASS); exit 1 = self-test failure.
 */
import { readFileSync } from "node:fs";
import { join, dirname } from "node:path";
import { fileURLToPath } from "node:url";
import assert from "node:assert/strict";

const root = join(dirname(fileURLToPath(import.meta.url)), "..");
const fixtureDir = join(root, "scripts", "fixtures", "health-rollups");

function loadJsonl(path) {
  const rows = [];
  const text = readFileSync(path, "utf8");
  const lines = text.split("\n");
  lines.forEach((line, i) => {
    const trimmed = line.trim();
    if (!trimmed) return;
    try {
      rows.push(JSON.parse(trimmed));
    } catch {
      console.warn(`WARN: malformed ledger line ${i + 1} in ${path} — skipped`);
    }
  });
  return rows;
}

const DEFAULT_BLENDED_RATE = 0.006;
const DEFAULT_EFFORT_MINUTES = 45;

function loadConfigQuality(path) {
  // Minimal YAML-free extraction: config is passed as JSON for this reference tool.
  // Real kbas-synthesize reads agents.config.yaml directly; this script accepts an
  // equivalent JSON shape for deterministic, dependency-free testing.
  const raw = JSON.parse(readFileSync(path, "utf8"));
  return {
    blendedRate: raw.quality?.cost_estimate?.blended_rate_per_1k_tokens_usd ?? DEFAULT_BLENDED_RATE,
    modelOverrides: raw.quality?.cost_estimate?.model_pricing_overrides || {},
    minutesByRole: raw.quality?.effort_baseline?.minutes_by_role || {},
    defaultMinutes: raw.quality?.effort_baseline?.default_minutes ?? DEFAULT_EFFORT_MINUTES,
  };
}

/** Round to the nearest 15 minutes — business-language display, never fake precision. */
function roundToQuarterHour(minutes) {
  return Math.round(minutes / 15) * 15;
}

/**
 * Exact arithmetic for the sums; rounding is a display concern only (project-health.md hard
 * rule). Grouped from usage-ledger.jsonl only — scorecards.jsonl shares session_id for
 * cross-reference elsewhere but contributes no field to this arithmetic (project-health.md
 * §Task Rollup step 1), so it isn't accepted here. A session with zero usage rows simply
 * doesn't exist in the output — never a zero-valued "ghost" row.
 */
export function computeTaskRollups(usageRows, quality) {
  const { blendedRate, modelOverrides, minutesByRole, defaultMinutes } = quality;
  const sessions = new Map();

  for (const row of usageRows) {
    if (row.session_id == null) continue;
    if (!sessions.has(row.session_id)) sessions.set(row.session_id, []);
    sessions.get(row.session_id).push(row);
  }

  const results = [];
  for (const [session_id, usage] of sessions) {
    const roleSequence = [...new Set(usage.map((r) => r.role).filter(Boolean))];

    const tokensTotal = usage.reduce((sum, r) => {
      if (typeof r.tokens_in === "number" && typeof r.tokens_out === "number") {
        return sum + r.tokens_in + r.tokens_out;
      }
      return sum;
    }, 0);

    // Cost: every row with tokens prices — model override if listed, else the blended rate.
    // No N/A case by design: a labeled guesstimate beats a feature nobody ever configures.
    // Rows with null tokens are excluded from the sum, not zeroed.
    let costUsdExact = 0;
    for (const r of usage) {
      if (typeof r.tokens_in !== "number" || typeof r.tokens_out !== "number") continue;
      const rate = modelOverrides[r.model]; // undefined when r.model is null/unlisted — falls through below
      if (rate) {
        costUsdExact += (r.tokens_in / 1000) * rate.input_per_1k_usd + (r.tokens_out / 1000) * rate.output_per_1k_usd;
      } else {
        costUsdExact += ((r.tokens_in + r.tokens_out) / 1000) * blendedRate;
      }
    }

    // A single-row session has no elapsed delta to measure (elapsed = 0), so time_saved
    // reports the full baseline for that role — expected for a guesstimate-grade estimate,
    // not corrected further here (would add branching for a case the "rough estimate"
    // framing already covers honestly).
    const timestamps = usage.map((r) => new Date(r.ts).getTime()).filter((t) => !Number.isNaN(t));
    const elapsedMinutesExact = timestamps.length >= 2
      ? (Math.max(...timestamps) - Math.min(...timestamps)) / 60000
      : 0;

    // Time saved: every distinct role in the session contributes its baseline (or the
    // fallback default_minutes) — always computed, same "guesstimate beats N/A" direction.
    const baselineSumExact = roleSequence.reduce(
      (sum, role) => sum + (minutesByRole[role] ?? defaultMinutes),
      0,
    );
    const timeSavedMinutesExact = baselineSumExact - elapsedMinutesExact;

    results.push({
      session_id,
      role_sequence: roleSequence,
      tokens_total: tokensTotal,
      cost_usd: Math.round(costUsdExact * 100) / 100,
      cost_display: costUsdExact > 0 && costUsdExact < 0.5 ? "<$1" : `$${Math.round(costUsdExact)}`,
      elapsed_minutes: Math.round(elapsedMinutesExact * 100) / 100,
      time_saved_minutes: Math.round(timeSavedMinutesExact * 100) / 100,
      time_saved_display: formatMinutes(roundToQuarterHour(timeSavedMinutesExact)),
    });
  }
  return results;
}

/** "~1h 15m" / "~45m" / "~0m" — business language, never raw decimal minutes. */
function formatMinutes(totalMinutes) {
  const sign = totalMinutes < 0 ? "-" : "";
  const abs = Math.abs(totalMinutes);
  const h = Math.floor(abs / 60);
  const m = abs % 60;
  if (h === 0) return `~${sign}${m}m`;
  if (m === 0) return `~${sign}${h}h`;
  return `~${sign}${h}h ${m}m`;
}

export function computeRoleRoi(usageRows) {
  const byRole = new Map();
  for (const row of usageRows) {
    if (!row.role) continue;
    if (!byRole.has(row.role)) byRole.set(row.role, { artifactIds: new Set(), tokenRows: [] });
    const bucket = byRole.get(row.role);
    if (row.artifact_id) bucket.artifactIds.add(row.artifact_id);
    if (typeof row.tokens_in === "number" && typeof row.tokens_out === "number") {
      bucket.tokenRows.push(row.tokens_in + row.tokens_out);
    }
  }
  const results = [];
  for (const [role, bucket] of byRole) {
    const tokensTotal = bucket.tokenRows.reduce((a, b) => a + b, 0);
    const tokensPerArtifact = bucket.tokenRows.length >= 3
      ? Math.round(tokensTotal / bucket.tokenRows.length)
      : null;
    results.push({
      role,
      artifact_count: bucket.artifactIds.size,
      tokens_total: tokensTotal,
      tokens_per_artifact: tokensPerArtifact,
      tokens_per_artifact_display: tokensPerArtifact == null ? "N/A" : String(tokensPerArtifact),
    });
  }
  return results.sort((a, b) => b.tokens_total - a.tokens_total);
}

function runSelfTest() {
  const usage = loadJsonl(join(fixtureDir, "usage-ledger.jsonl"));
  const quality = loadConfigQuality(join(fixtureDir, "quality-config.json"));

  const rollups = computeTaskRollups(usage, quality);
  const roi = computeRoleRoi(usage);

  // sess-1: lld (model override configured) + bedev (model NOT in overrides -> falls back
  // to blended rate, never N/A). Both rows must price; time_saved uses lld's override minutes
  // + bedev's kit-default minutes (bedev not in fixture's minutes_by_role override).
  const sess1 = rollups.find((r) => r.session_id === "sess-1");
  assert.ok(sess1, "sess-1 must be present");
  assert.ok(sess1.cost_usd > 0, "sess-1: cost_usd always computed — override row + blended-fallback row");
  assert.ok(sess1.time_saved_display.startsWith("~"), "sess-1: time_saved is a rounded, business-language string");

  // sess-2: single row, model not in overrides -> still prices via the blended rate (no N/A case).
  const sess2 = rollups.find((r) => r.session_id === "sess-2");
  assert.ok(sess2, "sess-2 must be present");
  assert.ok(sess2.cost_usd > 0, "sess-2: unlisted model still prices via blended rate, never null");

  // Row with session_id: null must be excluded entirely.
  assert.ok(!rollups.some((r) => r.session_id == null), "null session_id rows excluded");

  // Role ROI: bedev has < 3 token rows in fixture -> tokens_per_artifact null (N/A).
  const bedevRoi = roi.find((r) => r.role === "bedev");
  assert.ok(bedevRoi, "bedev role present in ROI");
  assert.equal(bedevRoi.tokens_per_artifact, null, "bedev: fewer than 3 rows -> N/A, not estimated");

  console.log("health-rollups self-test: PASS");
  console.log(JSON.stringify({ rollups, roi }, null, 2));
}

function main() {
  const args = process.argv.slice(2);
  if (args.includes("--self-test")) {
    runSelfTest();
    return;
  }
  const get = (flag) => {
    const i = args.indexOf(flag);
    return i >= 0 ? args[i + 1] : null;
  };
  const usagePath = get("--usage");
  const configPath = get("--config");
  if (!usagePath || !configPath) {
    console.error("Usage: node scripts/health-rollups.mjs --usage <path> --config <path>");
    console.error("   or: node scripts/health-rollups.mjs --self-test");
    process.exit(1);
  }
  const usage = loadJsonl(usagePath);
  const quality = loadConfigQuality(configPath);
  console.log(JSON.stringify(
    { task_rollups: computeTaskRollups(usage, quality), role_roi: computeRoleRoi(usage) },
    null,
    2,
  ));
}

main();
