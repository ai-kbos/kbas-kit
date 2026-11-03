#!/usr/bin/env node
'use strict';

if (process.env.KBAS_SKIP_POSTINSTALL === '1') {
  process.exit(0);
}

const { spawnSync } = require('child_process');
const path = require('path');

const root = path.resolve(__dirname, '..');
const installSh = path.join(root, 'install.sh');

const r = spawnSync('bash', [installSh], {
  stdio: 'inherit',
  cwd: root,
});

if (r.status !== 0) {
  console.error(
    '[kbas-kit] postinstall failed (non-fatal for some setups). Run: npx kbas-kit install or KBAS_SKIP_POSTINSTALL=1 npm i',
  );
}

process.exit(0);
