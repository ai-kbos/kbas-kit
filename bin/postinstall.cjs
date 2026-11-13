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
    '[kbas-kit] postinstall: install.sh exited with code ' + r.status +
    '. Skills not linked. Run manually: bash install.sh  or set KBAS_SKIP_POSTINSTALL=1 to suppress.',
  );
  process.exit(r.status ?? 1);
}

process.exit(0);
