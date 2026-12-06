#!/usr/bin/env node
/**
 * Local `npm install` → run husky. CI / publish without devDeps → no-op.
 */
import { createRequire } from 'node:module';
import { spawnSync } from 'node:child_process';

const require = createRequire(import.meta.url);
try {
  require.resolve('husky');
} catch {
  process.exit(0);
}

const result = spawnSync('husky', { stdio: 'inherit', shell: true });
process.exit(result.status === null ? 1 : result.status);