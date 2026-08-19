# Ideas worth stealing from gstack — parked for later

Split out of the aisdlc-vs-gstack comparison so that artifact stays a neutral comparison. This file is the "what
would we actually do about it" follow-up — not scheduled, not committed, just captured so it isn't lost.

Revised after the comparison's execution-model and memory sections were corrected: aisdlc's lack of a live browser
loop is a deliberate cost/control choice, not a missing feature, and the KB is already governed cross-session
memory. Recommendations below reflect that — nothing here proposes replacing the CI-test-authoring model, and one
item (session-to-session learning) was reframed because the original premise was wrong.

Source comparison: [aisdlc-vs-gstack canvas](/Users/zv/.cursor/projects/Users-zv-Dev-aisdlc-onboarding/canvases/aisdlc-vs-gstack.canvas.tsx).

## Prioritized

| Priority | Add to aisdlc | Why | Landing spot |
|---|---|---|---|
| P0 | Command-level destructive-op guardrail | `ask-vs-act` is a judgment call the model can skip under pressure. A literal command interceptor (`rm -rf`, `DROP TABLE`, force-push) is a hard backstop, not a prompt — the one gstack capability with no cost/control downside to adopting as-is. | New playbook + shell-level pre-exec hook, independent of any one role |
| P1 | Optional live-browser QA mode — opt-in, exploratory only | Not a replacement for `sdet`'s CI-wired tests. A live browser session catches visual regressions and flow friction a written test plan can't, for the specific moments (pre-release, staging walkthrough) where that's worth the per-run token cost. Must stay opt-in so it doesn't erode the human-checkpoint-before-execution model. | New skill or MCP browser-tool step, invoked explicitly by `qa`, never by default |
| P1 | Cross-model second opinion on reviewer output | `reviewer` is single-model. A second, differently-trained model catching what the first missed is cheap insurance on the highest-risk artifact. | Optional step in `reviewer` — invoke a second configured model, reconcile findings |
| P1 | Post-merge verification (canary-style) | The pipeline currently ends at PR. Nothing confirms the merged change is healthy in production — and unlike live browser automation, passive post-deploy monitoring doesn't fight the human-gated-execution thesis (it watches, it doesn't act). | New optional role or `aisdlc-enforce` CI job — smoke + error-rate watch after deploy |
| P2 | Semantic recall over the KB | The KB is already read/written every run — that part doesn't need fixing. What's actually missing is a similarity search over it: "have we hit something like this before" currently requires grepping `gaps.md`/ADRs by hand, no embedding layer. | Optional embedding index over `gaps.md` + ADR/LLD corpus, queried by `arch`/`adr` before drafting |
| P2 | Diagram rendering + stale-doc detection | `ba`/`arch`/`lld` already require Mermaid diagrams inline — the content exists. What's missing is rendering to image/PDF and a stale-doc check on hand-off, not diagram generation itself. | Render step for existing Mermaid blocks; extend `implement-stages.md` Stage 5 with a doc-staleness check |
| P3 | Self-upgrade daemon / hourly check | Nice distribution polish, but the explicit `aisdlc-upgrade` (ask-first, dry-run) is the more defensible default for an enterprise-governance tool — don't copy blindly. | Optional, low priority — conflicts with "ask, don't assume" hard rule if made silent |

## Don't copy the parts that fight aisdlc's own thesis

gstack's silent hourly auto-update, live-execution-by-default, and "just do it" sprint momentum are deliberate
choices for a solo founder optimizing for speed and willing to pay per-run token cost for fewer checkpoints. They
conflict with aisdlc's hard rule — ask, don't assume — and with the enterprise governance/compliance audience this
kit targets (finance, cannabis/regulated industries so far). Adopt the safety-rail, second-opinion, and
post-deploy-watch ideas as opt-in additions; leave silent automation and default-on live execution out.
