---
name: focustrack-change
description: Orchestrates any FocusTrack code change end to end - spec-first brief, implementation, parallel verification and review, spec sync and validation record. Use for feature requests, bug fixes, refactors or behavior changes in this Flutter/Windows app (reminders, popup, tasks, reports, settings, storage, tray, packaging), and for follow-ups such as "rerun", "fix the review findings", "update the previous change", "only re-verify", or "redo just the spec sync". Not for pure questions about the code (answer from docs/specs directly) or for harness retrospectives (use harness:evolve).
---

# FocusTrack change orchestrator

**Execution mode:** sub-agent delegation with a generator-verifier pair (implementer -> verifier + reviewer in parallel). No Workflow script: the steps are few and each needs judgment.

Why this shape: the app is small, so one implementer is enough; correctness risk sits in data/native compatibility, which an independent reviewer and a script-driven verifier catch better than self-review.

## Phase 0: Context check
- `_workspace/` exists and the user asks for a partial redo (e.g. "fix the review findings", "re-verify") -> rerun only that phase.
- `_workspace/` exists and this is a new request -> move it to `_workspace_<YYYYMMDD-HHMM>/`, then start fresh.
- No `_workspace/` -> start at Phase 1.
- Trivial change (one-line text/label fix, no behavior or data impact) -> do it directly in the main session, still following the spec-first rules and running `scripts/verify.ps1`; skip agents.

## Phase 1: Brief (main session)
1. Run `scripts/context.ps1 -Task <feature>` and open the module specs it lists (Entry Points + Data Flows).
2. Fill docs/change-template.md into `_workspace/01_brief.md`: request, specs read, acceptance criteria, owning layer and files (file:line from specs), data/native compatibility impact, edge cases, required checks.
3. If requirements change, update the contract spec now (spec before code).
4. Confirm with the user only when the brief changes stored data, native protocol names or release identity.

## Phase 2: Implement
`Agent(subagent_type: "focustrack-implementer")` with the brief path. Output: `_workspace/02_implementer_changes.md`.

## Phase 3: Verify and review (parallel, one message)
- `Agent(subagent_type: "focustrack-verifier")` -> `_workspace/03_verifier_evidence.md` (add `-Build` when native/startup/entrypoint code changed).
- `Agent(subagent_type: "focustrack-reviewer")` -> `_workspace/03_reviewer_findings.md`.

## Phase 4: Fix loop
If there are blocker/should-fix findings or failing checks, rerun Phase 2 with those files, then Phase 3. Max 2 rounds; after that report what remains instead of looping.

## Phase 5: Spec sync
`Agent(subagent_type: "focustrack-spec-keeper")` -> updated module specs + History rows, docs/validation.md entry, `_workspace/04_speckeeper_sync.md`.

## Phase 6: Report
Summarize to the user: what changed, actual verification results, review outcome, specs touched, and manual Windows checks still outstanding. Never claim a check that has no evidence.

## Data passing
Files in `_workspace/` named `{phase}_{agent}_{artifact}.md`; agents return a short summary. `_workspace/` is git-ignored and kept for audit.

## Error handling
- Agent failure: retry once; if it fails again, continue without it and state the gap in the report.
- Non-retryable failures (usage limit, auth, permission denied): do not retry; record progress in `_workspace/` and tell the user (include reset time for limits).
- Toolchain exit -1073741816: handled inside verify.ps1 (max 3 retries); persistent crash = "not verified".
- Do not fill in an agent's missing judgment yourself; only record facts you checked.

## Test scenarios
- Normal: "Make the default reminder interval 45 minutes" -> brief flags settings.md + legacy-missing-interval rule; implementer changes store default and tests; verifier passes; reviewer checks legacy data still loads as 60 or flags the contract conflict; spec keeper updates data/activity-store.md History.
- Error: verifier hits repeated -1073741816 -> report "analysis not verified", do not mark complete; reviewer finds a renamed channel method without C++ change -> Phase 4 round fixes both sides.
