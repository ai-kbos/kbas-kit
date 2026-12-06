import { readFileSync } from "node:fs";
import { parseMinimalYaml } from "../lib/scripts/minimal-yaml.mjs";
import { qualityFromConfigRoot } from "../lib/scripts/quality-config-core.mjs";

export { DEFAULT_BLENDED_RATE, DEFAULT_EFFORT_MINUTES, DEFAULT_QUALITY, qualityFromConfigRoot } from "../lib/scripts/quality-config-core.mjs";

/** JSON rollup-quality fixture or agents.config.yaml (minimal parse). */
export function loadConfigQuality(configPath) {
  const text = readFileSync(configPath, "utf8");
  if (configPath.endsWith(".json")) {
    return qualityFromConfigRoot(JSON.parse(text));
  }
  if (configPath.endsWith(".yaml") || configPath.endsWith(".yml")) {
    return qualityFromConfigRoot(parseMinimalYaml(text));
  }
  throw new Error(`loadConfigQuality: unsupported file type: ${configPath}`);
}