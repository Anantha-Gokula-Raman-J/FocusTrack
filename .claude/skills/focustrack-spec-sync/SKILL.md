---
name: focustrack-spec-sync
description: Updates FocusTrack module specs (docs/specs/<module>/...) after code changes - re-traces changed methods by line range, fixes Entry Points/Data Flows/Edge Cases, appends History rows, keeps index.md and the 600-line limit. Use after any change to lib/, windows/runner/ or scripts/, or when asked to "refresh/regenerate the specs". Not for changing product requirements (edit the contract specs instead).
---

# Spec sync

Why: specs are cheap context; they only save tokens if they are true. A stale file:line sends the next agent to the wrong code.

## Steps
1. Find what changed: `git diff --name-only <last spec commit>..HEAD` plus uncommitted files. The last spec commit is the `Commit:` in each spec header.
2. Map files to specs with docs/specs/index.md (each spec's `Source:` line lists its files).
3. For each changed method: `grep -n` its signature, read only its range, list project-owned calls, follow callees by range (depth ≤ 6). Unfound targets -> `external` / `unresolved`.
4. Update the six sections in place. Keep every section; write `None found` instead of deleting one. Names in Data Flows must appear in Entry Points or as a traced callee with file:line.
5. Update the header `Commit:`/`Generated:` and append a History row: `| date | commit | change | affected methods |`. Never delete rows.
6. New module/submodule -> add it to index.md (table + task lookup) and create `common/README.md` for a new module. Files moved -> update architecture.md source map.
7. `wc -l docs/specs/**/*.md`: any file over 600 lines gets split into `<submodule>/overview.md, apis-usecases.md, data-flows.md, entry-points.md, edge-cases.md, history.md` with a pointer file.
8. Spot-check three flow lines by grepping the method names at the stated lines.

## Contract vs module specs
Flat files in docs/specs/ (prompts.md, storage.md, …) are requirements; change them only when the user's requirement changes. Module specs describe implementation and follow the code.
