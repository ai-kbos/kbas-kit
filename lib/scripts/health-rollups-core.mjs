/**
 * Pure Task Rollup / Role ROI arithmetic (LLD-0004). No Node builtins — safe in browser.
 */

function roundToQuarterHour(minutes) {
  return Math.round(minutes / 15) * 15;
}

function formatMinutes(totalMinutes) {
  const sign = totalMinutes < 0 ? "-" : "";
  const abs = Math.abs(totalMinutes);
  const h = Math.floor(abs / 60);
  const m = abs % 60;
  if (h === 0) return `~${sign}${m}m`;
  if (m === 0) return `~${sign}${h}h`;
  return `~${sign}${h}h ${m}m`;
}

export function parseJsonl(text, sourceLabel = "ledger") {
  const rows = [];
  const lines = text.split("\n");
  lines.forEach((line, i) => {
    const trimmed = line.trim();
    if (!trimmed) return;
    try {
      rows.push(JSON.parse(trimmed));
    } catch {
      console.warn(`WARN: malformed ledger line ${i + 1} in ${sourceLabel} — skipped`);
    }
  });
  return rows;
}

export function hasSessionRollupData(usageRows) {
  return usageRows.some((r) => r.session_id != null);
}

export function computeTaskRollups(usageRows, quality) {
  const { blendedRate, modelOverrides, minutesByRole, defaultMinutes } = quality;
  const sessions = new Map();

  for (const row of usageRows) {
    if (row.session_id == null) continue;
    if (!sessions.has(row.session_id)) sessions.set(row.session_id, []);
    sessions.get(row.session_id).push(row);
  }

  const results = [];
  for (const [session_id, usage] of sessions) {
    const roleSequence = [...new Set(usage.map((r) => r.role).filter(Boolean))];

    const tokensTotal = usage.reduce((sum, r) => {
      if (typeof r.tokens_in === "number" && typeof r.tokens_out === "number") {
        return sum + r.tokens_in + r.tokens_out;
      }
      return sum;
    }, 0);

    let costUsdExact = 0;
    for (const r of usage) {
      if (typeof r.tokens_in !== "number" || typeof r.tokens_out !== "number") continue;
      const rate = modelOverrides[r.model];
      if (rate) {
        costUsdExact +=
          (r.tokens_in / 1000) * rate.input_per_1k_usd +
          (r.tokens_out / 1000) * rate.output_per_1k_usd;
      } else {
        costUsdExact += ((r.tokens_in + r.tokens_out) / 1000) * blendedRate;
      }
    }

    const timestamps = usage
      .map((r) => new Date(r.ts).getTime())
      .filter((t) => !Number.isNaN(t));
    const elapsedMinutesExact =
      timestamps.length >= 2
        ? (Math.max(...timestamps) - Math.min(...timestamps)) / 60000
        : 0;

    const baselineSumExact = roleSequence.reduce(
      (sum, role) => sum + (minutesByRole[role] ?? defaultMinutes),
      0,
    );
    const timeSavedMinutesExact = baselineSumExact - elapsedMinutesExact;

    results.push({
      session_id,
      role_sequence: roleSequence,
      tokens_total: tokensTotal,
      cost_usd: Math.round(costUsdExact * 100) / 100,
      cost_display: formatCostDisplay(costUsdExact),
      elapsed_minutes: Math.round(elapsedMinutesExact * 100) / 100,
      time_saved_minutes: Math.round(timeSavedMinutesExact * 100) / 100,
      time_saved_display: formatMinutes(roundToQuarterHour(timeSavedMinutesExact)),
    });
  }
  return results;
}

/** Business-language rounding: nearest $1, "<$1" below that — never a fake-precise cent amount. */
function formatCostDisplay(usd) {
  if (usd > 0 && usd < 0.5) return "<$1";
  return `$${Math.round(usd)}`;
}

export function summarizeRollupCostDisplay(rollups) {
  const exact = rollups.reduce((s, r) => s + (r.cost_usd || 0), 0);
  return formatCostDisplay(exact);
}

export function summarizeRollupTimeSavedDisplay(rollups) {
  if (rollups.length === 1 && rollups[0]?.time_saved_display) {
    return rollups[0].time_saved_display;
  }
  const minutes = rollups.reduce((s, r) => s + (r.time_saved_minutes || 0), 0);
  return formatMinutes(roundToQuarterHour(minutes));
}

export function computeRoleRoi(usageRows) {
  const byRole = new Map();
  for (const row of usageRows) {
    if (!row.role) continue;
    if (!byRole.has(row.role)) {
      byRole.set(row.role, { artifactIds: new Set(), tokenRows: [] });
    }
    const bucket = byRole.get(row.role);
    if (row.artifact_id) bucket.artifactIds.add(row.artifact_id);
    if (typeof row.tokens_in === "number" && typeof row.tokens_out === "number") {
      bucket.tokenRows.push(row.tokens_in + row.tokens_out);
    }
  }
  const results = [];
  for (const [role, bucket] of byRole) {
    const tokensTotal = bucket.tokenRows.reduce((a, b) => a + b, 0);
    const tokensPerArtifact =
      bucket.tokenRows.length >= 3
        ? Math.round(tokensTotal / bucket.tokenRows.length)
        : null;
    results.push({
      role,
      artifact_count: bucket.artifactIds.size,
      tokens_total: tokensTotal,
      tokens_per_artifact: tokensPerArtifact,
      tokens_per_artifact_display: tokensPerArtifact == null ? "N/A" : String(tokensPerArtifact),
    });
  }
  return results.sort((a, b) => b.tokens_total - a.tokens_total);
}

export function computeRollupsPayload(usageRows, quality) {
  const task_rollups = computeTaskRollups(usageRows, quality);
  const role_roi = computeRoleRoi(usageRows);
  const has_task_rollup = hasSessionRollupData(usageRows) && task_rollups.length > 0;
  return {
    task_rollups,
    role_roi,
    has_task_rollup,
    has_role_roi: role_roi.length > 0,
    total_cost_display: summarizeRollupCostDisplay(task_rollups),
    total_time_saved_display: summarizeRollupTimeSavedDisplay(task_rollups),
  };
}