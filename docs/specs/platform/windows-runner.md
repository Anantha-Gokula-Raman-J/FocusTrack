# Windows runner (native) spec
Source: windows/runner/flutter_window.cpp, windows/runner/main.cpp, windows/runner/legacy_compatibility.h | Language: C++ (Win32) | Commit: 2cc34a8 | Generated: 2026-12-01

## 1. Overview
Native half of the channel plus OS integration: tray icon/menu, popup placement on the monitor work area, hide-on-close/minimize, explicit quit, HKCU Run startup value, single-instance mutexes (current + legacy). Contract: windows.md, naming.md. Behavior here is only verifiable manually (see verification.md).

## 2. APIs and Use Cases
| API | Entry point (file:line) | Use case |
| --- | --- | --- |
| wWinMain | main.cpp:10 | Mutex gate, duplicate-launch message, start Flutter |
| FlutterWindow::OnCreate | flutter_window.cpp:46 | Add tray icon (:62), create channel (:63), install handler (:64) |
| channel handler `prompt` | flutter_window.cpp:66-79 | Save placement, WS_POPUP + TOOLWINDOW, 460x380 DIP bottom-right of work area, topmost, no activate |
| channel handler `dismiss` | flutter_window.cpp:80-81 | RestoreDashboardHidden |
| channel handler `open` | flutter_window.cpp:82-83 | MainWindow (restore style, show, foreground) |
| channel handler `quit` | flutter_window.cpp:84-85 | DestroyWindow |
| channel handler `startupEnabled` | flutter_window.cpp:86-94 | True if FocusTrack or legacy Run value exists |
| channel handler `startup` | flutter_window.cpp:95-112 | Write `"exe" --startup` or delete; then delete legacy value |
| channel handler `folder` | flutter_window.cpp:113-118 | ShellExecute open |
| FlutterWindow::MessageHandler | flutter_window.cpp:~132-170 | Tray, close/minimize, min size, TaskbarCreated |
| Emit / HideDashboard / RestoreDashboardHidden / MainWindow | flutter_window.cpp:17, 20, 24, 36 | Helpers |

## 3. Data Flows
- Close/minimize during popup: `WM_CLOSE or SC_MINIMIZE -> MessageHandler -> Emit("skip") -> WorkspaceController.dismiss`
- Close/minimize dashboard: `WM_CLOSE or SC_MINIMIZE -> MessageHandler -> HideDashboard` (app keeps running)
- Tray left click: `kTrayMessage WM_LBUTTONUP -> Emit("open")`
- Tray menu: `WM_RBUTTONUP -> TrackPopupMenu -> 1 Emit("open") | 2 Emit("logNow") | 3 Emit("quit")`
- Popup: `WindowsDesktop.showPrompt -> handler 'prompt' -> GetMonitorInfo(rcWork) -> SetWindowPos(HWND_TOPMOST, …)`
- Explorer restart: `TaskbarCreated -> Shell_NotifyIcon(NIM_ADD)`
- Second launch: `wWinMain -> CreateMutex(Local\FocusTrackActivityTracker) + CreateMutex(legacy) -> exists -> (no --startup) MessageBox -> exit`

## 4. Entry Points
| Entry point (method) | Usage summary | Input parameters |
| --- | --- | --- |
| wWinMain | Process entry | command_line (checks `--startup`) |
| FlutterWindow::OnCreate | Tray + channel setup | none |
| FlutterWindow::MessageHandler | Window/tray messages | hwnd, message, wparam, lparam |
| Emit | Native -> Dart event | event name |
| HideDashboard | Save placement (if not prompting) and hide | hwnd |
| RestoreDashboardHidden | Undo popup styles, restore saved placement hidden | hwnd |
| MainWindow | Show dashboard (maximized if it was) and foreground | hwnd |

## 5. Edge Cases
- Popup size scales by window DPI (MulDiv by GetDpiForWindow/96); minimum dashboard size 760x600 DIP, not applied while prompting (:135-139).
- `prompt` while already prompting is a no-op.
- Startup registry write failure -> `result->Error("startup", …)`.
- Legacy registry value and legacy mutex (`legacy_compatibility.h`, `Local\DaymarkActivityTracker`) are kept only for upgrades.
- `--startup` duplicate launches stay silent; interactive duplicates show an explanation.
- Not traced (Flutter template): Win32Window::Show / initial hidden-startup visibility in win32_window.cpp — `unresolved` for this spec.

## 6. History
| Date | Commit | Change | Affected methods |
| --- | --- | --- | --- |
| 2026-12-01 | 2cc34a8 | Initial module spec | wWinMain, OnCreate, channel handler, MessageHandler, helpers |
