#!/usr/bin/env node
/**
 * Gate for npm publish: required files on disk + included in npm pack tarball.
 */
import { execSync } from 'node:child_process';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');

const requiredOnDisk = [
  'install.sh',
  'ROLLOUT.md',
  'lib/playbooks/upgrade-kit-resolution.md',
  'lib/migrations/2.5.0-to-3.0.0.md',
  'lib/playbooks/engineering-standards.md',
  'prompt-set/kbas-onboard/SKILL.md',
  'prompt-set/kbas-upgrade/SKILL.md',
  'prompt-set/aisdlc-guide/SKILL.md',
  'VERSION',
  'LICENSE',
];

for (const rel of requiredOnDisk) {
  if (!fs.existsSync(path.join(root, rel))) {
    console.error(`npm-verify-pack: missing on disk: ${rel}`);
    process.exit(1);
  }
}

const version = fs.readFileSync(path.join(root, 'VERSION'), 'utf8').trim();
const pkg = JSON.parse(fs.readFileSync(path.join(root, 'package.json'), 'utf8'));
if (pkg.version !== version) {
  console.error(
    `npm-verify-pack: package.json ${pkg.version} != VERSION ${version} — run node scripts/sync-package-version.mjs`,
  );
  process.exit(1);
}

if (pkg.dependencies?.['@ai-kbos/kbas-kit']) {
  console.error('npm-verify-pack: remove self-dependency @ai-kbos/kbas-kit from package.json');
  process.exit(1);
}

const dryRun = execSync('npm pack --dry-run --ignore-scripts 2>&1', {
  cwd: root,
  encoding: 'utf8',
});

const mustBeInTarball = ['ROLLOUT.md', 'lib/migrations/', 'prompt-set/kbas-upgrade/'];
for (const needle of mustBeInTarball) {
  if (!dryRun.includes(needle)) {
    console.error(`npm-verify-pack: npm pack tarball missing ${needle}`);
    console.error(dryRun.slice(-2000));
    process.exit(1);
  }
}

console.log('npm-verify-pack: ok (disk + tarball)');
