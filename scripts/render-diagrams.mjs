#!/usr/bin/env node
/**
 * render-diagrams.mjs — optional Mermaid → SVG for KB markdown.
 *
 * Scans markdown under a KB path (or cwd) for ```mermaid fences, shells out to
 * `@mermaid-js/mermaid-cli` (`mmdc`) when available, writes sibling `.svg` files.
 * If mmdc is not installed: print a one-line skip and exit 0 (never blocks CI).
 *
 * Usage:
 *   node scripts/render-diagrams.mjs [kb-path]
 *   node scripts/render-diagrams.mjs --help
 *
 * Invoked optionally from the techwriter hand-off step — not from core
 * aisdlc-generate / aisdlc-refresh-kb paths.
 */
import { spawnSync } from "node:child_process";
import {
  existsSync,
  mkdirSync,
  readdirSync,
  readFileSync,
  writeFileSync,
  statSync,
} from "node:fs";
import { join, dirname, basename, extname, relative } from "node:path";
import { fileURLToPath } from "node:url";

const root = join(dirname(fileURLToPath(import.meta.url)), "..");

function usage() {
  console.log(`Usage: node scripts/render-diagrams.mjs [kb-path]
  kb-path  Knowledge-base root to scan (default: cwd)
Exit 0 always when mmdc missing; exit 1 only on unexpected I/O errors.`);
}

if (process.argv.includes("--help") || process.argv.includes("-h")) {
  usage();
  process.exit(0);
}

const kbPath = process.argv[2] ? join(process.cwd(), process.argv[2]) : process.cwd();

function findMmdc() {
  const which = spawnSync("which", ["mmdc"], { encoding: "utf8" });
  if (which.status === 0 && which.stdout.trim()) return which.stdout.trim();
  // npx fallback presence check — still no-op if package absent
  const npx = spawnSync("npx", ["--no-install", "mmdc", "--version"], {
    encoding: "utf8",
    shell: false,
  });
  if (npx.status === 0) return "npx-mmdc";
  return null;
}

function walkMd(dir, out = []) {
  if (!existsSync(dir)) return out;
  for (const name of readdirSync(dir)) {
    if (name === "node_modules" || name === ".git" || name === ".aisdlc") continue;
    const p = join(dir, name);
    let st;
    try {
      st = statSync(p);
    } catch {
      continue;
    }
    if (st.isDirectory()) walkMd(p, out);
    else if (st.isFile() && (extname(name) === ".md" || name.endsWith(".md.tmpl"))) out.push(p);
  }
  return out;
}

function extractMermaid(text) {
  const blocks = [];
  const re = /```mermaid\s*\n([\s\S]*?)```/gi;
  let m;
  let i = 0;
  while ((m = re.exec(text)) !== null) {
    blocks.push({ index: i++, body: m[1].trim() });
  }
  return blocks;
}

const mmdc = findMmdc();
if (!mmdc) {
  console.log(
    "render-diagrams: skip — @mermaid-js/mermaid-cli (mmdc) not installed. Install to enable SVG siblings.",
  );
  process.exit(0);
}

const files = walkMd(kbPath);
let rendered = 0;
let failed = 0;

for (const file of files) {
  const text = readFileSync(file, "utf8");
  const blocks = extractMermaid(text);
  if (!blocks.length) continue;

  const base = basename(file).replace(/\.md(\.tmpl)?$/, "");
  const outDir = join(dirname(file), `${base}.diagrams`);
  mkdirSync(outDir, { recursive: true });

  for (const block of blocks) {
    const mmdPath = join(outDir, `${block.index}.mmd`);
    const svgPath = join(outDir, `${block.index}.svg`);
    writeFileSync(mmdPath, block.body + "\n", "utf8");

    const args =
      mmdc === "npx-mmdc"
        ? ["--no-install", "mmdc", "-i", mmdPath, "-o", svgPath]
        : ["-i", mmdPath, "-o", svgPath];
    const cmd = mmdc === "npx-mmdc" ? "npx" : mmdc;
    const r = spawnSync(cmd, args, { encoding: "utf8" });
    if (r.status !== 0) {
      failed++;
      console.error(
        `render-diagrams: fail ${relative(root, file)}#${block.index}: ${(r.stderr || r.stdout || "").trim()}`,
      );
      continue;
    }
    rendered++;
    console.log(`render-diagrams: ${relative(process.cwd(), svgPath)}`);
  }
}

console.log(`render-diagrams: done (rendered=${rendered}, failed=${failed}, scanned=${files.length})`);
// Never fail the optional path for mermaid syntax errors — techwriter can fix next pass
process.exit(0);
