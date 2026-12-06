#!/usr/bin/env node
/**
 * Set package.json version from repo-root VERSION (single source of truth).
 */
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const version = fs.readFileSync(path.join(root, 'VERSION'), 'utf8').trim();
const pkgPath = path.join(root, 'package.json');
const pkg = JSON.parse(fs.readFileSync(pkgPath, 'utf8'));

const docsDir = path.join(root, "docs");
fs.writeFileSync(path.join(docsDir, "VERSION"), `${version}\n`);
const indexPath = path.join(docsDir, "index.html");
if (fs.existsSync(indexPath)) {
  const index = fs.readFileSync(indexPath, "utf8");
  const next = index.replace(
    /<span class="ver-pill" id="ver-pill">[^<]*<\/span>/,
    `<span class="ver-pill" id="ver-pill">v${version}</span>`,
  );
  if (next !== index) fs.writeFileSync(indexPath, next);
}

if (pkg.version === version) {
  process.stdout.write(`sync-package-version: already ${version} (docs synced)\n`);
  process.exit(0);
}

pkg.version = version;
fs.writeFileSync(pkgPath, `${JSON.stringify(pkg, null, 2)}\n`);
process.stdout.write(`sync-package-version: package.json → ${version}\n`);
