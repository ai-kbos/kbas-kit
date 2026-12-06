/**
 * Maintainer ROI preview markdown (LLD-0004). Deterministic — no hand sums.
 */
import {
  summarizeRollupCostDisplay,
  summarizeRollupTimeSavedDisplay,
} from "../lib/scripts/health-rollups-core.mjs";

export function buildRoiPreviewMarkdown({
  project,
  versionLabel,
  usageBasename,
  configBasename,
  generatedAt,
  taskRollups,
  roleRoi,
  toolName = "health-rollups.mjs",
}) {
  const lines = [
    `# ${project} — ROI preview (kbas ${versionLabel} · LLD-0004)`,
    "",
    `> **Maintainer preview — not public docs.** Generated ${generatedAt} by \`${toolName}\` from \`${usageBasename}\`. See kit documentation (Value / ROI).`,
    "",
    "## Executive summary",
    "",
    "| Metric | Value |",
    "|---|---|",
    `| Tasks with session data | ${taskRollups.length} |`,
    `| Estimated cost (sessions) | ~${summarizeRollupCostDisplay(taskRollups)} |`,
    `| Estimated time saved | ${summarizeRollupTimeSavedDisplay(taskRollups)} |`,
    "",
    "## Task Rollup (per session)",
    "",
    "| Session | Roles | Tokens | Cost (~) | Time saved (~) |",
    "|---|---|---|---|---|",
  ];

  for (const r of taskRollups) {
    const roles = Array.isArray(r.role_sequence) ? r.role_sequence.join(" → ") : r.role_sequence;
    lines.push(
      `| \`${r.session_id}\` | ${roles} | ${r.tokens_total} | ${r.cost_display} | ${r.time_saved_display} |`,
    );
  }

  lines.push(
    "",
    "## Role ROI",
    "",
    "| Role | Artifacts | Tokens (total) | Tokens / artifact |",
    "|---|---|---|---|",
  );
  for (const r of roleRoi) {
    lines.push(
      `| \`${r.role}\` | ${r.artifact_count} | ${r.tokens_total} | ${r.tokens_per_artifact_display} |`,
    );
  }

  lines.push(
    "",
    "## How to view",
    "",
    "1. **`<kb>/health.md`** — engineer/CTO tables (what `health.md.tmpl` renders when `has_task_rollup`).",
    "2. **`docs/dev/dashboard.html`** (maintainer debug UI only) — load ledger + config over HTTP.",
    "3. **Regenerate:** `node scripts/health-rollups.mjs --usage … --agents … --out-md …`",
    "",
    "---",
    "",
    `- **Tool:** \`health-rollups.mjs\` (deterministic arithmetic)`,
    `- **Config:** \`${configBasename}\` (\`quality.cost_estimate\` / \`quality.effort_baseline\`)`,
  );

  return `${lines.join("\n")}\n`;
}