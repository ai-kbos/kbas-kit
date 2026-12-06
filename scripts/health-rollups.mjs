#!/usr/bin/env node
/**
 * health-rollups.mjs — deterministic Task Rollup / Role ROI (LLD-0004, R-4).
 *
 * Usage:
 *   node scripts/health-rollups.mjs --usage <path> --agents <agents.config.yaml> [--json]
 *   node scripts/health-rollups.mjs --usage <path> --config <rollup-quality.json> [--json]
 *   node scripts/health-rollups.mjs --usage <path> --agents <path> --out-md <roi-preview.md> [--project name] [--json]
 *   node scripts/health-rollups.mjs --self-test
 */
import { readFileSync, writeFileSync } from "node:fs";
import { join, dirname, basename } from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";
import assert from "node:assert/strict";
import {
  parseJsonl,
  computeRollupsPayload,
  computeTaskRollups,
  computeRoleRoi,
} from "../lib/scripts/health-rollups-core.mjs";
import { loadConfigQuality } from "./quality-config.mjs";
import { buildRoiPreviewMarkdown } from "./render-roi-markdown.mjs";

const root = join(dirname(fileURLToPath(import.meta.url)), "..");
const fixtureDir = join(root, "scripts", "fixtures", "health-rollups");

export {
  parseJsonl,
  computeTaskRollups,
  computeRoleRoi,
  computeRollupsPayload,
  hasSessionRollupData,
  summarizeRollupCostDisplay,
  summarizeRollupTimeSavedDisplay,
} from "../lib/scripts/health-rollups-core.mjs";
export { loadConfigQuality, qualityFromConfigRoot } from "./quality-config.mjs";
export { parseMinimalYaml } from "../lib/scripts/minimal-yaml.mjs";

export function loadJsonl(path) {
  return parseJsonl(readFileSync(path, "utf8"), path);
}

function readKitVersion() {
  try {
    return readFileSync(join(root, "VERSION"), "utf8").trim();
  } catch {
    // Expected: VERSION missing (e.g. running from a non-package checkout) — version is optional display info.
    return null;
  }
}

function readProjectKbasVersion(agentsPath) {
  if (!agentsPath) return null;
  try {
    const text = readFileSync(agentsPath, "utf8");
    const m = text.match(/^kbas_version:\s*["']?([^"'\n#]+)/m);
    return m ? m[1].trim() : null;
  } catch {
    // Expected: agentsPath missing/unreadable — version is optional display info, never required.
    return null;
  }
}

function parseArgs(argv) {
  const get = (flag) => {
    const i = argv.indexOf(flag);
    return i >= 0 ? argv[i + 1] : null;
  };
  return {
    usage: get("--usage"),
    config: get("--config"),
    agents: get("--agents"),
    outMd: get("--out-md"),
    project: get("--project") || "project",
    json: argv.includes("--json"),
    selfTest: argv.includes("--self-test"),
  };
}

function resolveQuality({ config, agents }) {
  if (agents) return { quality: loadConfigQuality(agents), configBasename: basename(agents) };
  if (config) return { quality: loadConfigQuality(config), configBasename: basename(config) };
  throw new Error("pass --agents <agents.config.yaml> or --config <rollup-quality.json>");
}

function runRollups({ usagePath, config, agents }) {
  const usageRows = loadJsonl(usagePath);
  const { quality, configBasename } = resolveQuality({ config, agents });
  return { usageRows, ...computeRollupsPayload(usageRows, quality), configBasename };
}

function runSelfTest() {
  const usage = loadJsonl(join(fixtureDir, "usage-ledger.jsonl"));
  const quality = loadConfigQuality(join(fixtureDir, "quality-config.json"));

  const rollups = computeTaskRollups(usage, quality);
  const roi = computeRoleRoi(usage);

  const sess1 = rollups.find((r) => r.session_id === "sess-1");
  assert.ok(sess1, "sess-1 must be present");
  assert.ok(sess1.cost_usd > 0, "sess-1: cost_usd always computed");
  assert.ok(sess1.time_saved_display.startsWith("~"), "sess-1: time_saved display");

  const sess2 = rollups.find((r) => r.session_id === "sess-2");
  assert.ok(sess2, "sess-2 must be present");
  assert.ok(sess2.cost_usd > 0, "sess-2: blended rate prices unlisted model");

  assert.ok(!rollups.some((r) => r.session_id == null), "null session_id rows excluded");

  const bedevRoi = roi.find((r) => r.role === "bedev");
  assert.ok(bedevRoi, "bedev role present in ROI");
  assert.equal(bedevRoi.tokens_per_artifact, null, "bedev: <3 rows -> N/A");

  console.log("health-rollups self-test: PASS");
  console.log(JSON.stringify({ rollups, roi }, null, 2));
}

function main() {
  const args = parseArgs(process.argv.slice(2));
  if (args.selfTest) {
    runSelfTest();
    return;
  }
  if (!args.usage) {
    console.error("Usage: node scripts/health-rollups.mjs --usage <path> (--agents <yaml> | --config <json>) [--out-md <path>] [--project name] [--json]");
    console.error("   or: node scripts/health-rollups.mjs --self-test");
    process.exit(1);
  }
  try {
    const result = runRollups({
      usagePath: args.usage,
      config: args.config,
      agents: args.agents,
    });
    const payload = {
      task_rollups: result.task_rollups,
      role_roi: result.role_roi,
      has_task_rollup: result.has_task_rollup,
      has_role_roi: result.has_role_roi,
      total_cost_display: result.total_cost_display,
      total_time_saved_display: result.total_time_saved_display,
    };

    if (args.outMd) {
      const versionLabel =
        readProjectKbasVersion(args.agents) || readKitVersion() || "kit";
      const md = buildRoiPreviewMarkdown({
        project: args.project,
        versionLabel,
        usageBasename: basename(args.usage),
        configBasename: result.configBasename,
        generatedAt: new Date().toISOString().slice(0, 10),
        taskRollups: result.task_rollups,
        roleRoi: result.role_roi,
      });
      writeFileSync(args.outMd, md);
      console.log(`wrote ${args.outMd}`);
    }

    if (args.json || !args.outMd) {
      console.log(JSON.stringify(payload, null, 2));
    }
  } catch (err) {
    console.error(err.message || err);
    process.exit(1);
  }
}

const isCliEntry =
  process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href;
if (isCliEntry) main();