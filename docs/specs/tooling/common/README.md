# tooling module spine
Source: scripts/, packaging/, Launch FocusTrack.cmd | Language: PowerShell | Commit: 2cc34a8 | Generated: 2026-12-01

## Responsibility
Repeatable developer checks and Windows packaging. Agents use these as the verification harness. Contracts: verification.md, release.md, publication.md.

## Shared helpers
- scripts/flutter-environment.ps1 — finds Flutter via `-FlutterSdk`, FLUTTER_ROOT or PATH; sets TEMP/TMP to work/temp.

## Submodules
- `verification-scripts.md` — verify.ps1, analyze.ps1, check-architecture.ps1, context.ps1.
- `packaging.md` — package-windows.ps1, launcher, packaging/ notices.

## Cross-module flows
- `verify.ps1 -> check-architecture.ps1 -> dart format check -> analyze (or analyze.ps1 JIT) -> flutter test --no-pub --concurrency=1 -> (-Build) flutter build windows --release`

## Outputs
work/ (logs, temp, screenshots), build/, dist/ — generated, never authoritative, never committed.
