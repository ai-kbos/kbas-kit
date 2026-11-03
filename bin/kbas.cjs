#!/usr/bin/env node
'use strict';

const { spawnSync } = require('child_process');
const fs = require('fs');
const path = require('path');

const root = path.resolve(__dirname, '..');
const installSh = path.join(root, 'install.sh');

function runInstall(extraArgs) {
  if (!fs.existsSync(installSh)) {
    console.error('kbas-kit: install.sh not found at', installSh);
    process.exit(1);
  }
  const r = spawnSync('bash', [installSh, ...extraArgs], {
    stdio: 'inherit',
    cwd: root,
  });
  process.exit(r.status === null ? 1 : r.status);
}

const args = process.argv.slice(2);

if (args[0] === '--version' || args[0] === '-v') {
  // eslint-disable-next-line global-require
  console.log(require('../package.json').version);
  process.exit(0);
}

if (args.length === 0 || args[0] === 'install') {
  runInstall(args[0] === 'install' ? args.slice(1) : args);
}

console.error('Usage: kbas [install] | kbas --version');
process.exit(1);
