<!-- aisdlc partial: rendered into the {{scope_floor}} placeholder of implementing role skills. -->
<!-- Controlled by agents.config.yaml.conventions.scope_floor. -->
<!-- enabled=false → emit nothing (placeholder resolves to empty string). -->
<!-- enabled=true  → emit the block below with thresholds interpolated. -->

## When NOT to invoke this skill (scope floor)

Full contract: `{{lib_path}}/playbooks/scope-floor.md` (inverse of `ask-vs-act.md` hard-ASK triggers).

If **all** hold — ≤ {{scope_floor_max_files}} file(s), ≤ {{scope_floor_max_loc}} LOC, no API/schema/event/boundary/NFR/compliance/dep impact, covered by an existing test → **STOP**. Reply one line:

`Below KBAS scope floor — fix manually, no skill needed.`

Do not run pre-flight. Do not read lighthouse files. Append a usage-ledger line with `deflected_below_floor: true`.
