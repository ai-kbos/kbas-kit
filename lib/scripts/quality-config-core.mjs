/**
 * Normalize agents.config.yaml `quality.*` for Task Rollup arithmetic (no I/O).
 */

export const DEFAULT_BLENDED_RATE = 0.006;
export const DEFAULT_EFFORT_MINUTES = 90;

/** @param {Record<string, unknown>} root — full agents config or `{ quality: {...} }` JSON fixture */
export function qualityFromConfigRoot(root) {
  const q = root?.quality ?? {};
  return {
    blendedRate:
      q.cost_estimate?.blended_rate_per_1k_tokens_usd ?? DEFAULT_BLENDED_RATE,
    modelOverrides: q.cost_estimate?.model_pricing_overrides || {},
    minutesByRole: q.effort_baseline?.minutes_by_role || {},
    defaultMinutes: q.effort_baseline?.default_minutes ?? DEFAULT_EFFORT_MINUTES,
  };
}

export const DEFAULT_QUALITY = qualityFromConfigRoot({});