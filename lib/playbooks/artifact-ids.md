# Artifact IDs, numbering & versioning (shared)

> Author: Gautam V
> Generic. Used by every role that produces a numbered artifact. **No skill writes a numbered artifact without consulting this playbook.**

## Why

Three problems this solves:

1. **Duplicate output** — same Jira invoked twice → two LLDs for the same feature.
2. **Hard to reference** — "the order LLD" is ambiguous; `LLD-0042` is not.
3. **Lost revisions** — material rewrites either overwrite history (bad) or fork uncontrollably (worse).

One mechanism: **typed monotonic id** + **`artifact_version`** + **`supersedes` / `superseded_by`**.

## Id schema

`<TYPE>-<NNNN>` — uppercase type, zero-padded 4-digit number, monotonically increasing per type per project.

| Artifact | Type prefix | Filename | Singleton? |
|---|---|---|---|
| ADR | `ADR` | `adr/ADR-NNNN-<kebab-title>.md` | no |
| LLD | `LLD` | `services/<svc>/lld/LLD-NNNN-<kebab-title>.md` | no |
| PRD | `PRD` | `prd/PRD-NNNN-<kebab-title>.md` | no |
| PR-FAQ | `PFAQ` | `pm/PFAQ-NNNN-<kebab-title>.md` | no |
| Cross-team plan | `XTP` | `tpm/XTP-NNNN-<kebab-title>.md` | no |
| Arch spec | `ARCH` | `arch/ARCH-NNNN-<kebab-title>.md` | no |
| Test plan | `TP` | `qa/TP-NNNN-<kebab-title>.md` | no |
| Automation note | `AUTO` | `qa/AUTO-NNNN-<kebab-title>.md` | no |
| Runbook | `RB` | `runbooks/RB-NNNN-<svc>-<alert>.md` | no |
| SLO doc | `SLO` | `runbooks/SLO-NNNN-<svc>.md` | no |
| Sprint plan | `SP` | `scrum/SP-NNNN-<sprint-id>.md` | no |
| Retro | `RETRO` | `scrum/RETRO-NNNN-<sprint-id>.md` | no |
| Dev doc | `DOC` | `docs/dev/DOC-NNNN-<topic>.md` | no |
| User doc | `UDOC` | `docs/user/UDOC-NNNN-<topic>.md` | no |
| DoR / DoD | `DOR-DOD` | `scrum/DOR-DOD.md` | **yes** |
| Capability map | `CAP-MAP` | `arch/CAP-MAP.md` | **yes** |
| Gap | `G` | row inside `gaps.md` (3-digit padding) | n/a |
| Waiver | `W-<artifact-id>-<n>` | row inside artifact + `gaps.md` | n/a |

> **Singletons** (one per project) skip the number. Renaming a singleton requires an ADR.
> **Tech-spec / DDD / ms-boundary / events / pipelines / infra-landscape / frontend-landscape** are KB lighthouse files — they have **paths**, not numeric ids. They are not authored by these skills; they are emitted by `aisdlc-discover` / `aisdlc-synthesize`.

## The counter file

`<kb_path>/.aisdlc/counters.json`:

```json
{
  "aisdlc_version": "2.3.0",
  "updated_at": "2026-05-22T05:00:00Z",
  "counters": {
    "ADR": 17,
    "LLD": 42,
    "PRD": 8,
    "PFAQ": 3,
    "XTP": 5,
    "ARCH": 2,
    "TP": 19,
    "AUTO": 6,
    "RB": 11,
    "SLO": 4,
    "SP": 7,
    "RETRO": 7,
    "DOC": 12,
    "UDOC": 4,
    "G": 119,
    "W": 6
  }
}
```

`counters[T]` = **highest id used** for type `T`. Next id = `counters[T] + 1`.

> **`G` (gaps)** lives in `counters.json.counters.G` like every other type — single source of truth. The legacy `gap-counter.json` is retired; if `aisdlc-refresh-kb` finds one, it migrates the value into `counters.G` and deletes the stale file.

## Allocation algorithm (atomic per skill invocation)

When a role is about to write an artifact:

1. **Read** `<kb>/.aisdlc/counters.json`.
2. **Scan** the target directory for existing files matching `<TYPE>-*.md` and **reconcile**: if filesystem max > counter, raise counter to filesystem max (someone hand-created an artifact; honor it).
3. **Search for duplicate intent** before allocating:
   - For artifacts driven by a Jira / OKR id: glob `<dir>/<TYPE>-*-<jira-or-okr>*.md`.
   - For artifacts driven by `<svc>` + `<alert>`: glob the runbook dir for the same combo.
   - For singletons: check the file exists.
4. **If duplicate match found** → **STOP and ASK** the user (exact prompt below). Do NOT allocate a new id silently.
5. **If no duplicate** → allocate `next = counters[T] + 1`, increment, write counters.json **before** writing the artifact (so two parallel invocations don't collide).
6. **Write** the artifact with the allocated id.
7. **Update** `counters.json.updated_at`.

### Duplicate-intent ASK script (verbatim — every role uses this)

```
A {{TYPE}} for this driver already exists:
  {{existing_id}} — {{existing_title}} (status: {{existing_status}})
  {{existing_path}}

Pick one:
  [1] Update IN-PLACE (status stays / flips per change). artifact_version += 1, supersedes = null.
  [2] Create a NEW REVISION as {{TYPE}}-{{nextN}} ({{kebab_title}}-v2). supersedes = {{existing_id}}, prior is marked superseded_by.
  [3] Cancel; the existing artifact already covers this work.

Reply 1 / 2 / 3.
```

Do NOT proceed without explicit user choice.

## Artifact frontmatter (required on every numbered artifact)

```yaml
---
id: LLD-0042
type: LLD
artifact_version: 1
status: Draft           # Draft | Review | Approved | Implemented | Superseded
created_at: 2026-05-22
updated_at: 2026-05-22
authors: [Gautam V]
supersedes: null        # or "LLD-0041" if this is a major revision
superseded_by: null     # set on the OLD file when superseded
linked:
  jira: [TOTCM-1234]
  adr: [ADR-0007]
  prd: [PRD-0008]
  service: otc-order-service
---
```

> Every numbered artifact template (PRD, PR-FAQ, LLD, ADR, etc.) MUST start with this frontmatter. The id and type fields are non-negotiable.

## In-place vs major revision (versioning rules)

Use **in-place edit** when:
- Adding sections, refining acceptance criteria, fixing typos.
- Status transition (Draft → Review → Approved → Implemented).
- Adding a waiver row.
- Adding linked Jira / ADR / PR.
- Re-rendering with new template version.

Bump **`artifact_version`** by 1 in-place; keep id and filename identical.

Use **major revision (new file)** when:
- The decision / scope materially changed.
- The original was wrong and must remain authoritative for audit.
- A new ADR supersedes the original's premise.

Major revision rules:
1. Allocate a fresh id (`LLD-0043`).
2. Filename suffix: `-v2`, `-v3`, etc., is **discouraged in 1.x** — prefer fresh id with `supersedes:` link. (Suffix `-v<n>` is reserved for cases where the project policy requires preserving the kebab-title.)
3. Set `supersedes: LLD-0042` on the new file.
4. Set `superseded_by: LLD-0043` and `status: Superseded` on the old file.
5. Cross-link in PR description and gap rows.
6. **Never delete the old file.**

## Reconciliation (when counters drift)

`aisdlc-refresh-kb` runs the reconciliation step:

1. Walk every typed dir.
2. For each type, find the max id from filesystem.
3. If `counters[T] != filesystem_max[T]` → bump `counters[T] = max(counters[T], filesystem_max[T])` and log a `WARN: counter drift on <T>`.
4. Detect orphaned versioning: a file with `supersedes: X` where `X` is not `Superseded` → flag in refresh report.
5. Detect dangling supersession: a file marked `Superseded` whose `superseded_by` points to a non-existent id → flag.

## Per-role contract (one-liner each)

Every numbered-artifact role MUST:

- Call the **allocation algorithm** before writing.
- Use the **duplicate-intent ASK script** verbatim when a duplicate driver is detected.
- Write the artifact with the **required frontmatter** populated.
- Update `counters.json` before writing the artifact (atomicity).
- Cross-link `supersedes` / `superseded_by` for major revisions.

## Output reporting (terse, every role)

After writing, print exactly:

```
{{TYPE}}-{{NNNN}} (v{{artifact_version}}) — {{path}} — status: {{status}}
```

That's the canonical reference shorthand. Anyone can find the artifact from this one line.

## See also

- `<kb>/.aisdlc/counters.json` — the live counter state.
- `<kb>/gaps.md` — `G-` and `W-` rows.
- `aisdlc-refresh-kb` — reconciliation hook.
- `aisdlc-generate` — initializes `counters.json` (Phase 0).
