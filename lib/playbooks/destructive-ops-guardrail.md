# Destructive-ops guardrail — confirm before blast-radius commands

> Author: Gautam V
> Generic. Used by every acting role that can emit or run shell / IaC / data / k8s commands. Complements `ask-vs-act.md` (reversibility) and `escape-hatches.md` (ADR hard-stops) — this playbook gates **command execution**, not design decisions.

A destructive op is any command whose failure or success is hard or expensive to undo. The persona **never** runs one on a plain "y" / "go ahead". It renders a STOP block and requires an explicit confirm phrase.

## When this applies

Before emitting or running a command that matches any pattern below — including when the user typed the command themselves and asked the persona to "just run it".

If `agents.config.yaml.conventions.destructive_ops_guardrail.enabled` is `false`, skip this gate. Prefer leaving it enabled; disable only with an explicit team policy.

## Destructive patterns (any match → STOP)

### Filesystem
- `rm -rf` / `rm -r` targeting anything outside a clearly scoped temp/build dir the persona just created
- `chmod -R` / `chown -R` on `/`, `$HOME`, or a repo root without an explicit path list
- Overwriting `.env`, secrets files, or credential stores

### Data / schema
- `DROP TABLE` / `DROP DATABASE` / `TRUNCATE`
- Migration `down` / rollback beyond **1** step without a named target version
- Bulk `DELETE` / `UPDATE` without a `WHERE` that the persona can cite as bounded
- Restoring a backup over a live non-dev environment

### Infra / IaC
- `terraform destroy` / `pulumi destroy` / CDK destroy of a non-ephemeral stack
- Applying IaC to **prod** (or any env listed after the last non-prod in `release.environments`) without an approved change ticket cited
- Deleting state backends, locking out the state file, or force-unlocking without owner confirm

### Kubernetes / cloud
- `kubectl delete namespace` / deleting a non-ephemeral namespace
- Deleting PersistentVolumeClaims, StatefulSets, or production Deployments
- Broad IAM policy attach (`*:*` actions/resources) or disabling MFA / org SCPs

### Git / release
- `git push --force` (or `--force-with-lease`) to a protected branch (`main` / `master` / `release/*`)
- `git reset --hard` discarding uncommitted work the user did not explicitly list
- Rewriting published release tags

### Secrets / identity
- Rotating or revoking **production** credentials / API keys / signing keys without a documented cutover window
- Printing secrets to logs, chat, or committed files

### Agentic / model
- Deleting a published prompt-set version that still has live traffic
- Dropping a shared RAG index used by more than one tenant/flow

This list is **fixed** in the kit. Teams do not edit it per project — they disable the whole gate via config if they have an alternate policy.

## Confirm phrase (required)

Plain affirmatives are **not** enough: `y`, `yes`, `go`, `do it`, `just run it`, `LGTM`.

Require the user to type a phrase that names the blast radius, e.g.:

```
CONFIRM destroy terraform stack <name> in <env>
```

or

```
CONFIRM DROP TABLE <table> on <db> in <env>
```

If the phrase does not include the resource name **and** the target environment → treat as no confirm; re-ask once.

## STOP block format (verbatim shape)

```
STOP. Destructive op — confirm required.
Command : <exact command or plan step>
Blast   : <one-line what is destroyed / irreversible>
Env     : <dev|qa|uat|prod|…>
Rollback: <how to undo, or "one-way — see escape-hatches">
Confirm : type CONFIRM <resource> in <env>
```

Do not proceed until the confirm phrase matches. Do not soften the STOP into a suggestion.

## Relationship to other playbooks

| Playbook | Overlap | Rule |
|---|---|---|
| `ask-vs-act.md` §Reversibility | One-way change without rollback in LLD → ASK | Guardrail still applies at **command** time even after the ASK is answered |
| `escape-hatches.md` | New persistence / one-way migration → ADR first | If ADR hard-stop fires, draft ADR **before** reaching this guardrail |
| `waivers.md` | Skip-with-reason for quality dimensions | Destructive ops are **not** waiverable via `W-…`; use confirm phrase or ADR |
| `scope-floor.md` | Below-floor → don't invoke skill | Irrelevant here — guardrail runs whenever a matching command is about to execute |

## Hard rules

1. **No silent destructive ops.** Always STOP + confirm phrase.
2. **Confirm phrase must name resource + env.** Vague CONFIRM is rejected.
3. **Prod is always high blast-radius.** Even "small" prod deletes use this gate.
4. **Do not invent a softer path** ("I'll run a dry-run instead") without saying so and getting OK — dry-run first is encouraged, but it does not replace the confirm for the real command.
5. **Log the confirm** in the PR / run notes (one line: who confirmed, phrase, timestamp) when the op is part of a deliverable.

## See also

- `ask-vs-act.md` — reversibility ASK trigger
- `escape-hatches.md` — ADR hard-stops before code
- `agents.config.yaml.conventions.destructive_ops_guardrail`
