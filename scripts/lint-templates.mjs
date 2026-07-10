#!/usr/bin/env node
/**
 * lint-templates.mjs — fail CI on role-skill template hygiene bugs.
 *
 * Checks (lib/role-skills/*.tmpl only):
 *   1. No literal `_aisdlc-lib/` refs (must use `{{lib_path}}/`).
 *   2. No duplicate consecutive numbering inside "## Playbooks consulted" lists.
 *   3. No unresolved `{{placeholder}}` that isn't a known mustache token
 *      (we only flag obviously-broken `{{ }}` with empty names / spaces).
 *
 * Usage: node scripts/lint-templates.mjs
 * Exit 0 = clean; exit 1 = failures printed to stderr.
 */
import { readdirSync, readFileSync } from "node:fs";
import { join, dirname } from "node:path";
import { fileURLToPath } from "node:url";

const root = join(dirname(fileURLToPath(import.meta.url)), "..");
const dir = join(root, "lib", "role-skills");
const files = readdirSync(dir).filter((f) => f.endsWith(".tmpl"));

const errors = [];

for (const file of files) {
  const path = join(dir, file);
  const text = readFileSync(path, "utf8");
  const lines = text.split("\n");

  // 1. dangling _aisdlc-lib/
  lines.forEach((line, i) => {
    if (line.includes("_aisdlc-lib/")) {
      errors.push(`${file}:${i + 1}: literal _aisdlc-lib/ — use {{lib_path}}/ instead\n  ${line.trim()}`);
    }
  });

  // 2. duplicate numbering in Playbooks consulted section
  const playbooks = text.match(/## Playbooks[\s\S]*?(?=\n## |\Z)/);
  if (playbooks) {
    const block = playbooks[0];
    const nums = [...block.matchAll(/(?:^|\}\})(\d+)\. /gm)].map((m) => Number(m[1]));
    const seen = new Set();
    for (const n of nums) {
      if (seen.has(n)) {
        errors.push(`${file}: duplicate playbook list number ${n}. (list: ${nums.join(", ")})`);
        break;
      }
      seen.add(n);
    }
  }

  // 3. broken placeholders: empty or whitespace-only names
  const bad = [...text.matchAll(/\{\{\s*([#/^!]?)([^}]*)\}\}/g)];
  for (const m of bad) {
    const name = (m[2] || "").trim();
    if (!name) {
      const idx = text.slice(0, m.index).split("\n").length;
      errors.push(`${file}:${idx}: empty {{ }} placeholder`);
    }
  }
}

if (errors.length) {
  console.error(`lint-templates: ${errors.length} error(s)\n`);
  for (const e of errors) console.error(`  ✗ ${e}`);
  process.exit(1);
}

console.log(`lint-templates: ok (${files.length} templates)`);
