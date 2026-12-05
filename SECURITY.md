# Security Policy

## Supported versions

| Version | Supported |
|---|---|
| Latest minor (`3.x`) | ✅ |
| Older majors | ❌ — upgrade via `lib/migrations/` |

## Reporting a vulnerability

**Do not open a public issue.**

Report privately via [GitHub Security Advisories](https://github.com/ai-kbos/kbas-kit/security/advisories/new).

Include:
- Kit version (`cat VERSION`)
- Description of the vulnerability
- Steps to reproduce
- Potential impact

We'll acknowledge within 72 hours and aim to ship a patch within 14 days for confirmed issues.

## Scope

kbas-kit is a filesystem-only CLI/library tool — it reads and writes local files; it has no server, no network calls, and stores no credentials. The main attack surfaces are:

- **Template injection** — malicious content in `agents.config.yaml` or KB files rendered into skill output
- **Path traversal** — crafted `path` values in `repos.list` writing outside the intended KB directory
- **Supply-chain** — `install.sh` / `postinstall.cjs` running untrusted scripts on install

Out of scope: AI tool behaviour, third-party model outputs, issues in tools that consume the emitted skills.
