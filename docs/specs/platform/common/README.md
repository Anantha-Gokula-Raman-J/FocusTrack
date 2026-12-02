# platform module spine
Source: lib/platform/windows_desktop.dart, windows/runner/ | Language: Dart + C++ (Win32) | Commit: 2cc34a8 | Generated: 2026-12-01

## Responsibility
The `focustrack/windows` MethodChannel protocol. Dart side (`WindowsDesktop`) turns typed calls into method names and native method calls into `DesktopEvent`s. Native side (`FlutterWindow`, `wWinMain`) owns tray, popup placement, hide-on-close, startup registry, single-instance mutexes. Contracts: windows.md, naming.md.

## Shared types
- `native` = `MethodChannel('focustrack/windows')` — windows_desktop.dart:3 (re-exported by main.dart).
- `DesktopEvent { skip, logNow, open, quit }` — windows_desktop.dart:5.
- Protocol, Dart -> native: `folder(path)`, `open`, `prompt`, `dismiss`, `quit`, `startup(bool)`, `startupEnabled -> bool`.
- Protocol, native -> Dart: `skip`, `logNow`, `open`, `quit` (unknown names ignored).

## Submodules
- `windows-channel.md` — Dart adapter.
- `windows-runner.md` — C++ runner handlers and window messages.

## Cross-module flows
- Outbound: `WorkspaceController -> WindowsDesktop.<call> -> MethodChannel -> FlutterWindow handler`
- Inbound: `FlutterWindow::MessageHandler -> Emit -> MethodChannel -> WindowsDesktop.listen -> WorkspaceController listener`

## Rule
Method names are a cross-language contract: change Dart and C++ together and update windows.md.
