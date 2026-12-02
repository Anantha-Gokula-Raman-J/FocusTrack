---
name: focustrack-verify
description: Runs and interprets FocusTrack verification - scripts/verify.ps1 (architecture guard, format, analysis, tests), the JIT analyzer fallback, the optional Windows Release build, and the manual Windows checklist. Use whenever a change needs pass/fail evidence or the user asks to "run the checks", "verify", "run tests" or "build release". Not for packaging a distributable ZIP (see docs/specs/tooling/packaging.md).
---

# Verify

Why: this host's Dart toolchain sometimes crashes with exit -1073741816 after printing output, so "it printed PASS" is not evidence. Evidence is an exit code from this run.

## Steps
1. From the repo root in PowerShell: `scripts/verify.ps1` (add `-Build` when windows/runner, startup, entrypoint or packaging-related code changed; add `-UseJitAnalyzer` if the standard analyzer aborts; `-Diagnostics` for verbose test output).
2. Record per step: command, exit code, summary line (e.g. "All tests passed", analyzer "No issues found", test count).
3. verify.ps1 retries only -1073741816, at most 3 times. If it still fails, try the individual command once with diagnostics; if that also crashes, report "not verified" for that step.
4. Fallback build when the parent Flutter process crashes: CMake `-S windows -B build/windows/x64`, then MSBuild `build/windows/x64/INSTALL.vcxproj /p:Configuration=Release /p:Platform=x64`; require exit 0 and fresh artifacts.
5. Map the change to the coverage table in docs/specs/verification.md and list which invariants are covered by tests that ran.
6. List the manual checks that apply and were not done: tray startup, close/minimize hide, popup placement/DPI/multi-monitor, clipboard paste, startup after sign-in, clean PC.

## Never
- Read old logs in work/ as current evidence.
- Claim a rebuilt executable or clean-PC result without this run's evidence.
