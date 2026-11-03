#!/usr/bin/env node
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const required = [
  'install.sh',
  'lib/playbooks/engineering-standards.md',
  'prompt-set/kbas-onboard/SKILL.md',
  'prompt-set/aisdlc-guide/SKILL.md',
  'VERSION',
  'LICENSE',
];

for (const rel of required) {
  const p = path.join(root, rel);
  if (!fs.existsSync(p)) {
    console.error(`npm-verify-pack: missing ${rel}`);
    process.exit(1);
  }
}

const version = fs.readFileSync(path.join(root, 'VERSION'), 'utf8').trim();
const pkg = JSON.parse(fs.readFileSync(path.join(root, 'package.json'), 'utf8'));
if (pkg.version !== version) {
  console.error(
    `npm-verify-pack: package.json version ${pkg.version} != VERSION ${version} — run node scripts/sync-package-version.mjs`,
  );
  process.exit(1);
}

console.log('npm-verify-pack: ok');
