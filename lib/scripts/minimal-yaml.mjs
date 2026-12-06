/**
 * Minimal YAML parser for agents.config.yaml subsets (no deps).
 * Browser + Node safe — used by quality-config and maintainer dashboard.
 */

export function parseScalar(s) {
  if (!s || s === "null" || s === "~") return null;
  if (s === "true") return true;
  if (s === "false") return false;
  if (!Number.isNaN(Number(s))) return Number(s);
  return s.replace(/^["']|["']$/g, "");
}

export function parseInlineArray(s) {
  s = s.trim().replace(/^\[|\]$/g, "");
  if (!s.trim()) return [];
  return s.split(",").map((x) => parseScalar(x.trim()));
}

export function parseInlineMap(s) {
  const obj = {};
  const parts = s.split(/,\s+(?=\w+: )/);
  parts.forEach((p) => {
    const ci = p.indexOf(": ");
    if (ci !== -1) {
      obj[p.slice(0, ci).trim()] = parseScalar(p.slice(ci + 2).trim());
    }
  });
  return obj;
}

/** Handles the subset of agents.config.yaml KBAS skills need (maps, lists, scalars). */
export function parseMinimalYaml(text) {
  const lines = text.split("\n");
  const root = {};
  const stack = [{ obj: root, indent: -1 }];
  let i = 0;

  function cur() {
    return stack[stack.length - 1];
  }

  while (i < lines.length) {
    const raw = lines[i];
    i += 1;
    const stripped = raw.replace(/#.*$/, "").trimEnd();
    if (!stripped.trim()) continue;

    const indent = stripped.search(/\S/);
    const content = stripped.trim();

    while (stack.length > 1 && cur().indent >= indent) stack.pop();

    if (content.startsWith("- ")) {
      const val = content.slice(2).trim();
      const parent = cur().obj;
      const key = cur().listKey;
      if (key !== undefined) {
        if (!Array.isArray(parent[key])) parent[key] = [];
        if (val.includes(": ") || val.match(/^\w+: /)) {
          parent[key].push(parseInlineMap(val));
        } else {
          parent[key].push(parseScalar(val));
        }
      }
      continue;
    }

    const colonIdx = content.indexOf(": ");
    const colonEnd = content.endsWith(":");

    if (colonIdx !== -1) {
      const key = content.slice(0, colonIdx).trim().replace(/^- /, "");
      const val = content.slice(colonIdx + 2).trim();
      const parent = cur().obj;

      if (val === "" || val === "|" || val === ">") {
        parent[key] = {};
        stack.push({ obj: parent[key], indent, listKey: undefined });
      } else if (val.startsWith("[")) {
        parent[key] = parseInlineArray(val);
      } else {
        parent[key] = parseScalar(val);
      }
    } else if (colonEnd) {
      const key = content.slice(0, -1).trim();
      const parent = cur().obj;
      let ni = i;
      while (ni < lines.length && !lines[ni].trim()) ni += 1;
      if (ni < lines.length && lines[ni].trim().startsWith("- ")) {
        parent[key] = [];
        stack.push({ obj: parent, indent, listKey: key });
      } else {
        parent[key] = {};
        stack.push({ obj: parent[key], indent });
      }
    }
  }
  return root;
}