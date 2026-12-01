# Windows channel (Dart adapter) spec
Source: lib/platform/windows_desktop.dart | Language: Dart | Commit: 2cc34a8 | Generated: 2026-12-01

## 1. Overview
`WindowsDesktop` (const, windows_desktop.dart:8) is the only Dart code allowed to call `invokeMethod`/`setMethodCallHandler` (presentation is guarded by check-architecture.ps1). Tests substitute it or mock the channel.

## 2. APIs and Use Cases
| API | Entry point (file:line) | Use case |
| --- | --- | --- |
| openFolder | windows_desktop.dart:10 | Open the data folder in Explorer |
| openDashboard | windows_desktop.dart:11 | Show the full dashboard window |
| showPrompt | windows_desktop.dart:12 | Turn the window into the bottom-right popup |
| dismiss | windows_desktop.dart:13 | Restore dashboard style, hidden |
| quit | windows_desktop.dart:14 | Destroy the window (exit) |
| startupEnabled | windows_desktop.dart:15-16 | Query the HKCU Run value; null -> false |
| setStartup | windows_desktop.dart:17-18 | Write/remove the HKCU Run value |
| listen | windows_desktop.dart:19-32 | Install/remove the inbound event handler |

## 3. Data Flows
- Outbound: `WorkspaceController.showPrompt -> WindowsDesktop.showPrompt -> native.invokeMethod('prompt')` (same shape for every outbound call)
- Inbound: `native method call -> listen handler -> match DesktopEvent.name -> handler(event)`; no match -> ignored
- Teardown: `WorkspaceController.dispose -> listen(null) -> setMethodCallHandler(null)`

## 4. Entry Points
| Entry point (method) | Usage summary | Input parameters |
| --- | --- | --- |
| openFolder | `folder` | path: String |
| openDashboard | `open` | none |
| showPrompt | `prompt` | none |
| dismiss | `dismiss` | none |
| quit | `quit` | none |
| startupEnabled | `startupEnabled` | none |
| setStartup | `startup` | enabled: bool |
| listen | Single handler (last caller wins) | handler or null |

## 5. Edge Cases
- Unknown inbound method names are silently ignored.
- Native `startup` error surfaces as a PlatformException -> WorkspaceController.save shows the error.
- Only one handler exists per channel; a second WorkspaceController would replace the first (one controller per shell is required).

## 6. History
| Date | Commit | Change | Affected methods |
| --- | --- | --- | --- |
| 2026-12-01 | 2cc34a8 | Initial module spec | all WindowsDesktop methods |
