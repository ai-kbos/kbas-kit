#!/usr/bin/env node
/**
 * @deprecated Use health-rollups.mjs --out-md. Forwards argv for existing scripts/docs.
 */
import { spawnSync } from "node:child_process";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const rollupsCli = join(dirname(fileURLToPath(import.meta.url)), "health-rollups.mjs");
const argv = process.argv.slice(2);
const forwarded = [];

for (let i = 0; i < argv.length; i += 1) {
  if (argv[i] === "--out" && argv[i + 1]) {
    forwarded.push("--out-md", argv[i + 1]);
    i += 1;
  } else {
    forwarded.push(argv[i]);
  }
}

if (!forwarded.includes("--agents") && !forwarded.includes("--config")) {
  console.error(
    "Usage: node scripts/render-roi-preview.mjs --usage <path> (--agents <yaml> | --config <json>) --out <md> [--project name] [--json]",
  );
  console.error("Prefer: node scripts/health-rollups.mjs --usage … --agents … --out-md …");
  process.exit(1);
}

const r = spawnSync(process.execPath, [rollupsCli, ...forwarded], { stdio: "inherit" });
process.exit(r.status ?? 1);