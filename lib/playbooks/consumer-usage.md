# Consumer usage — token-efficient AI-SDLC (LLD-0001)

> Author: Gautam V
> Source of truth for how teams use KBAS/AI-SDLC efficiently. Referenced by `aisdlc-guide`, all role skills, and `engineering-standards.md`. Do not duplicate these rules inline in prompts — reference this file.

---

## 1. LLD granularity — one epic per LLD

- One LLD covers one epic or feature, not one story.
- All story ids for the epic live in the LLD §2 scope table as references. They are not expanded into per-story sections.
- If the domain is too broad for one LLD (complexity split signal fires — see `lld-complexity-split.md`), produce N standalone sibling LLDs, each bounded to a subdomain. No parent LLD.

## 2. LLD intake — ask, don't assume

Before the LLD Draft is written, the following must be provided or explicitly waived:

| Required input | What to provide |
|---|---|
| Story ids | Full list for the epic, not a sample |
| Acceptance criteria | URL / file reference per story (not inline paste) |
| Figma / design | Link to approved frame (if UI work) |
| API contracts | Endpoint spec or OpenAPI ref (if BE integration) |
| Edge cases | List per story or epic |
| Error states | List per story or epic |
| Integration points | Services, events, or external systems touched |

Missing item = open question in the ask-log (§2.2 of the LLD). The ask-log must be empty or all rows waived before implementation starts.

## 3. Approved LLD is the single source of truth

- After an LLD reaches `Approved`, all implementation, review, and defect discussions reference the LLD — not the Jira, not the Figma, not the original requirement re-pasted in chat.
- Do not re-feed acceptance criteria or story text to an AI tool when the LLD exists. Pass `LLD-NNNN` instead.

## 4. No implementation before Approved

- No code is written while LLD status is `Draft` or `Review`.
- Defects: fix only the affected code/files. Update the LLD only when the requirement, design, or technical approach has changed (not for code-only fixes).

## 5. Dev and review invocation shape

**Right:**
```
/bedev LLD-0042, PROJ-101 — repo owner/svc@feature/PROJ-101 — src/checkout/cart.ts
```

**Wrong (avoid):**
```
/bedev Here is the full story: As a user I want to ... Acceptance criteria: 1) ... 2) ... 3) ...
```

Rules:
- Provide `LLD-NNNN` + story id(s) + `owner/repo@branch` + explicit file paths or globs.
- No multi-repo scan — scope the context; do not let the AI infer it.
- Reviewer: provide `owner/repo@branch` + `LLD-NNNN`; no full epic narrative.

## 6. Model selection

- Default: **Auto** for LLD authoring, implementation, and routine defect fixes.
- Switch to a stronger model only for: Figma/image-heavy work, pixel-perfect UI, or complex cross-service architectural reasoning that stalls on Auto.
- Do not upgrade model habitually — treat it as an escape hatch.

## 7. No Plan Mode after Approved LLD

- Do not enter Plan Mode (e.g. Cursor's Think / Plan step) when the LLD is already `Approved`.
- The approved LLD is the implementation plan. Re-planning at code time wastes tokens and risks scope drift.
- Exception: if the dev genuinely discovers a missing design decision not in the LLD, stop and update the LLD (bump `artifact_version`), do not use Plan Mode as a substitute.

## 8. Reviewer — always against repo + branch + LLD

```
/reviewer owner/repo@feature/PROJ-101 — LLD-0042
```

- Run `/reviewer` before manual PR review.
- The reviewer validates the diff is within LLD scope, not re-judges the requirements.

## 9. KB hygiene — standards live in the KB, not in prompts

- Coding standards, coverage targets, lint rules, branch conventions → `engineering-standards.md` in the KB.
- Architecture decisions → ADRs in `<kb>/adr/`.
- Do not repeat KB prose in every prompt. Reference the KB; let the AI read it.
- Keep the KB current: run `/kbas-refresh-kb` when code drifts from the last snapshot; run `/kbas-cleanup` periodically to remove stale/orphaned artifacts.

## 10. KBAS maintenance routing

> Full routing table with "Why" column and disambiguation notes: `aisdlc-guide` §Step 3. When unsure, run `/aisdlc-guide`.

---

## 11. LLD versioning policy

- **Draft state:** overwrite freely; do not bump `artifact_version`; do not populate `supersedes`/`superseded_by`. Git holds the history.
- **Post-Approved changes:** increment `artifact_version` in-place (v1 → v2). Never create a new `LLD-NNNN` for a version bump.
- **Supersede** (new `LLD-NNNN`) only when: (a) feature scope fundamentally changes such that the old LLD would mislead a developer, or (b) bounded-context ownership transfers to a different squad. This is rare — default is always in-place.
