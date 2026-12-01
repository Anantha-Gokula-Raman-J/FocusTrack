# Development harness
Start every task with AGENTS.md and scripts/context.ps1 -Task <feature>.
Required specs, task-to-file mapping and edge cases live in docs/specs/.
Run scripts/verify.ps1 for architecture guards, formatting, analysis and tests.
Use -UseJitAnalyzer in this sandbox if the standard analyzer aborts.
Use -Build to include a Windows Release build.
Record actual evidence and outstanding manual checks in docs/validation.md.

Generated work/, build/ and dist/ are not authoritative source. Do not read scratch backups to infer current behavior.

Claude Code harness: CLAUDE.md imports AGENTS.md; `.claude/skills/focustrack-change` orchestrates implementer -> (verifier + reviewer) -> spec-keeper using `_workspace/` files. Module specs (docs/specs/index.md -> <module>/) give file:line entry points and data flows; read source by range only. Harness changes are logged in the CLAUDE.md change history (use harness:evolve for retrospectives).
