---
name: "Migration / upgrade issue"
about: Problem upgrading between kit versions, running kbas-upgrade, or following a migration guide
title: "migration(<from>-to-<to>): <one-line description>"
labels: ["migration", "triage"]
assignees: ''
type: Bug
---

<!--
  AI-TRIAGE NOTE: Migration issues often affect many consumers simultaneously.
  Include exact version numbers and the migration step that failed — this is the most important information.
-->

## Upgrade path

**From version:** <!-- e.g. 3.1.6 -->
**To version:** <!-- e.g. 3.2.0 -->
**Migration guide followed:** <!-- e.g. lib/migrations/3.1.6-to-3.2.0.md, or "none found" -->

## Step that failed

<!-- Quote the exact step number and text from the migration guide, or describe what you ran. -->

## Command run

```bash
# paste the exact command(s) you ran
```

## Error or wrong output

```
# paste error message or wrong output
```

## Environment

| Field | Value |
|---|---|
| Kit install method | `npm install` / `git clone` / `./install.sh` |
| Node.js version | |
| OS | |
| AI tool | e.g. Claude Code, Cursor |
| `agents.config.yaml` `kbas_version` before upgrade | |
| `agents.config.yaml` `kbas_version` after upgrade | |

## Relevant `agents.config.yaml` snippet

```yaml
# paste kbas_version, arch.styles, emit_targets
```

## State after failure

<!-- What is the current state of your KB and config? Partially migrated? Rolled back? -->

- [ ] Rolled back successfully
- [ ] Partially migrated — KB or config in inconsistent state
- [ ] Unknown

## Steps already tried

- [ ] Re-ran `./install.sh`
- [ ] Re-ran `/kbas-refresh-skills`
- [ ] Checked for hand-edits to generated files
- [ ] Ran `kbas-upgrade` dry-run first

## Additional context

<!-- Logs, KB tree output, diff of broken vs expected files, or anything else. -->
