# Verification scripts spec
Source: scripts/verify.ps1, scripts/analyze.ps1, scripts/check-architecture.ps1, scripts/context.ps1 | Language: PowerShell | Commit: 2cc34a8 | Generated: 2026-12-01

## 1. Overview
The automated gate for every change. Contract: verification.md (commands, coverage map, toolchain crash policy).

## 2. APIs and Use Cases
| API | Entry point (file:line) | Use case |
| --- | --- | --- |
| verify.ps1 | scripts/verify.ps1:1 `param(FlutterSdk, Build, UseJitAnalyzer, Diagnostics)` | Full gate |
| analyze.ps1 | scripts/analyze.ps1:1 `param(FlutterSdk)` | Bounded JIT analysis-server fallback |
| check-architecture.ps1 | scripts/check-architecture.ps1:1-44 | Required harness files, layer boundaries, naming guards |
| context.ps1 | scripts/context.ps1:1-13 `param(Task)` | Print required contract specs for a feature |

## 3. Data Flows
- Gate: `verify.ps1 -> check-architecture.ps1 -> format check -> analysis -> flutter test -> (-Build) release build`
- Context: `context.ps1 -Task <feature> -> prints docs/specs/{README, index, product, architecture, edge-cases, verification, features} + feature contract`

## 4. Entry Points
| Entry point (method) | Usage summary | Input parameters |
| --- | --- | --- |
| verify.ps1 | Fails closed; retries only exit -1073741816, max 3 | -FlutterSdk, -Build, -UseJitAnalyzer, -Diagnostics |
| analyze.ps1 | Fails on errors/warnings or incomplete output | -FlutterSdk |
| check-architecture.ps1 | Throws on first violation | none |
| context.ps1 | Task ∈ prompts, settings, reports, storage, windows, ui, release, naming, architecture | -Task |

## 5. Edge Cases
- Host toolchain may exit -1073741816 (invalid handle) even after printing results; an empty or old log is not a pass.
- check-architecture rules: main.dart ≤30 lines and no class/Widget/Timer; domain imports no Flutter/dart:io/sibling layers; presentation has no MethodChannel/invokeMethod/store.change/data/todos/days; application has no BuildContext/data imports/store.change/data; package and identity names are FocusTrack (Daymark literals only in migration/compat files).
- Required harness files list (check-architecture.ps1:3) includes docs/specs/index.md; renaming or deleting specs breaks the gate.
- UI_SCREENSHOTS=1 writes widget renders to work/screenshots (not live Windows captures).

## 6. History
| Date | Commit | Change | Affected methods |
| --- | --- | --- | --- |
| 2026-12-01 | 2cc34a8 | Initial module spec; context.ps1 and check-architecture.ps1 now include docs/specs/index.md | context.ps1, check-architecture.ps1 |
