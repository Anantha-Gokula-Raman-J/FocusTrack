# Packaging spec
Source: scripts/package-windows.ps1, scripts/make-icon.ps1, packaging/, Launch FocusTrack.cmd | Language: PowerShell / cmd | Commit: 2cc34a8 | Generated: 2026-12-01

## 1. Overview
Builds the portable Windows x64 folder + ZIP with exe, Flutter data/DLLs, app-local CRT, notices, LICENSE, START-HERE and SHA256SUMS. Contracts: release.md, publication.md.

## 2. APIs and Use Cases
| API | Entry point (file:line) | Use case |
| --- | --- | --- |
| package-windows.ps1 | scripts/package-windows.ps1:1-6 `param(ReleaseDirectory, RuntimeDirectory*, FlutterSdk*, OutputDirectory)` | Create dist/FocusTrack-<version>-Windows-x64 and ZIP |
| Launch FocusTrack.cmd | Launch FocusTrack.cmd | Run build/windows/x64/runner/Release/focustrack.exe |
| make-icon.ps1 | scripts/make-icon.ps1:1 `param(Out, PreviewDir)` | Regenerate windows/runner/resources/app_icon.ico (ink squircle, paper check-in ring, marigold now dot, check mark above 24 px) |

## 3. Data Flows
- Release: `verify.ps1 -Build -> package-windows.ps1 -> copy Release bundle + CRT + packaging/* + LICENSE -> SHA256SUMS -> ZIP` then extract and validate every hash (manual step required by release.md)

## 4. Entry Points
| Entry point (method) | Usage summary | Input parameters |
| --- | --- | --- |
| package-windows.ps1 | Requires runtime CRT dir and Flutter SDK; use a fresh output dir | -ReleaseDirectory, -RuntimeDirectory, -FlutterSdk, -OutputDirectory |
| make-icon.ps1 | Draws each size natively with System.Drawing and writes a PNG-entry ICO; rebuild the runner after | -Out, -PreviewDir (optional PNGs) |

## 5. Edge Cases
- Never package after a failed build (would ship an old exe).
- Never include personal JSON/backups.
- A version bump must update pubspec, the Preferences label, package name, docs and instructions together.
- dist/ and work/ are generated and excluded from source commits.
- Tray sizes (16-24 px) drop the check mark and thicken the ring; changing the icon needs a Release rebuild (it is a Win32 resource).

## 6. History
| Date | Commit | Change | Affected methods |
| --- | --- | --- | --- |
| 2026-12-01 | 2cc34a8 | Initial module spec | package-windows.ps1 |
| 2026-12-02 | uncommitted | Version 1.3.0+6 package name; START-HERE describes the new icon, day-wise tasks, start of day, Days and current test counts; make-icon.ps1 added | package-windows.ps1, make-icon.ps1 |
