@AGENTS.md

## Harness: FocusTrack development

**Goal:** Ship spec-first, verified changes to the FocusTrack offline Windows activity tracker without breaking user data or the native protocol.

**Invocation:** For any code change request (feature, fix, refactor, rerun or follow-up on a previous change) use the `focustrack-change` skill. Answer pure questions about the code directly from docs/specs. Use `harness:evolve` for harness retrospectives.

**Change history:**
| Date | Change | Target | Reason |
| --- | --- | --- | --- |
| 2026-11-02 | Specs-first AGENTS.md, scripts/context.ps1, architecture guard and verify scripts (pre-v2 baseline) | AGENTS.md, docs/specs, scripts | Layered refactor; agents reread main.dart for every change |
| 2026-12-01 | Harness v2: agents implementer/reviewer/verifier/spec-keeper; skills focustrack-change (orchestrator), focustrack-verify, focustrack-spec-sync | .claude/ | Make the AGENTS.md workflow executable by role with independent review and evidence |
| 2026-12-01 | Module specs (project-spec-builder layout) added under docs/specs/<module>/ with index.md; context.ps1 prints module spec paths; check-architecture requires index.md | docs/specs, scripts | Give agents method-level entry points and data flows so source is read by range only |
| 2026-12-02 | E2E and coverage tooling: scripts/e2e.ps1, scripts/coverage.ps1, verify.ps1 -E2E (shared helpers in flutter-environment.ps1) | scripts, docs/specs/verification.md | Verify journeys on the real Windows embedder and enforce per-layer line coverage; unit tests alone missed read-only save, snackbar and popup chip bugs |

<!-- spec-builder:start -->
## Specs before source
1. Before reading any source for a task, open `docs/specs/index.md` and the matching spec's Entry Points and Data Flows.
2. Read source only for the methods those sections name, by line range.
3. When a source change affects a spec, update that spec's affected sections and append a History row in the same change.
<!-- spec-builder:end -->
