# Windows runner (native) spec
Source: windows/runner/flutter_window.cpp, windows/runner/win32_window.cpp (theme only), windows/runner/main.cpp, windows/runner/legacy_compatibility.h | Language: C++ (Win32) | Commit: 2cc34a8 | Generated: 2026-12-01

## 1. Overview
Native half of the channel plus OS integration: tray icon/menu, popup placement on the monitor work area, hide-on-close/minimize, explicit quit, HKCU Run startup value, single-instance mutexes (current + legacy). Contract: windows.md, naming.md. Behavior here is only verifiable manually (see verification.md).

## 2. APIs and Use Cases
| API | Entry point (file:line) | Use case |
| --- | --- | --- |
| wWinMain | main.cpp:10 | Mutex gate, duplicate-launch message, start Flutter |
| FlutterWindow::OnCreate | flutter_window.cpp:48 | Add tray icon (:64; loads the SM_CXSMICON-sized frame of IDI_APP_ICON at :62 so the tray is crisp), create channel (:65), install handler (:66) |
| channel handler `prompt` | flutter_window.cpp:68-92 | Save placement, WS_POPUP + TOOLWINDOW, 460x380 DIP bottom-right of work area, topmost, no activate; a minimized (iconic) window is restored straight into the popup rect via SetWindowPlacement(SW_SHOWNOACTIVATE) (:81) |
| channel handler `dismiss` | flutter_window.cpp:93-94 | RestoreDashboardHidden |
| channel handler `open` | flutter_window.cpp:95-96 | MainWindow (restore style, show, foreground) |
| channel handler `quit` | flutter_window.cpp:97-98 | DestroyWindow |
| channel handler `startupEnabled` | flutter_window.cpp:99-107 | True if FocusTrack or legacy Run value exists |
| channel handler `startup` | flutter_window.cpp:108-125 | Write `"exe" --startup` or delete; then delete legacy value |
| channel handler `folder` | flutter_window.cpp:126-131 | ShellExecute open |
| channel handler `theme` | flutter_window.cpp:132-134 | "light" -> kLight, "dark" -> kDark, anything else -> kSystem; `Win32Window::SetThemeMode` stores it and re-applies the title bar |
| Win32Window::SetThemeMode / UpdateTheme | win32_window.cpp:286 and :293 (UpdateTheme, now a member; called from :149, :219, :227) | Explicit Light/Dark sets DWMWA_USE_IMMERSIVE_DARK_MODE directly; System reads HKCU ...\Personalize AppsUseLightTheme (missing or unreadable -> light, so Dark -> System never leaves a dark title bar) |
| FlutterWindow::MessageHandler | flutter_window.cpp:150-190 | Tray, close/minimize, min size, TaskbarCreated |
| Emit / HideDashboard / RestoreDashboardHidden / MainWindow | flutter_window.cpp:17, 20, 24, 36 | Helpers |

## 3. Data Flows
- Close/minimize during popup: `WM_CLOSE or SC_MINIMIZE -> MessageHandler -> Emit("skip") -> WorkspaceController.dismiss`
- Close/minimize dashboard: `WM_CLOSE or SC_MINIMIZE -> MessageHandler -> HideDashboard` (app keeps running)
- Tray left click: `kTrayMessage WM_LBUTTONUP -> Emit("open")`
- Tray menu: `WM_RBUTTONUP -> TrackPopupMenu -> 1 Emit("open") | 2 Emit("logNow") | 3 Emit("quit")`
- Popup: `WindowsDesktop.showPrompt -> handler 'prompt' -> GetMonitorInfo(rcWork) -> SetWindowPos(HWND_TOPMOST, …)`
- Explorer restart: `TaskbarCreated -> Shell_NotifyIcon(NIM_ADD)`
- Theme: `WorkspaceController -> WindowsDesktop.setTheme -> handler 'theme' -> SetThemeMode -> UpdateTheme -> DwmSetWindowAttribute(DWMWA_USE_IMMERSIVE_DARK_MODE)`
- Windows colours change: `WM_DWMCOLORIZATIONCOLORCHANGED or WM_SETTINGCHANGE("ImmersiveColorSet") -> Win32Window::MessageHandler -> UpdateTheme` (honours the stored choice; only System follows the registry)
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
| MainWindow | Show dashboard (maximized if it was, including minimized-from-maximized via WPF_RESTORETOMAXIMIZED) and foreground; restores a minimized window | hwnd |

## 5. Edge Cases
- Popup size scales by window DPI (MulDiv by GetDpiForWindow/96); minimum dashboard size 760x600 DIP, not applied while prompting (:135-139).
- `prompt` while already prompting is a no-op.
- Theme: the choice lives in memory (Dart re-sends it at every start; default System until then). The popup (WS_POPUP, no caption) has no title bar to colour. WM_SETTINGCHANGE is handled in the base Win32Window::MessageHandler, so it is reached only if the Flutter engine's top-level handler does not consume it (manual check: live Windows light/dark switch with System default).
- Startup registry write failure -> `result->Error("startup", …)`.
- Legacy registry value and legacy mutex (`legacy_compatibility.h`, `Local\DaymarkActivityTracker`) are kept only for upgrades.
- `--startup` duplicate launches stay silent; interactive duplicates show an explanation.
- Launch is hidden (`--startup` or not); the OnCreate comment (flutter_window.cpp:139-140) now states that Dart sends `open` on the first run of a new day (start of day) as well as for tray actions. Comment-only change; native behaviour unchanged. Manual check: at sign-in `SetForegroundWindow` (MainWindow, :39) may be refused by the Windows foreground lock and only flash the taskbar button.
- Not traced (Flutter template): Win32Window::Show / initial hidden-startup visibility in win32_window.cpp — `unresolved` for this spec.

## 6. History
| Date | Commit | Change | Affected methods |
| --- | --- | --- | --- |
| 2026-12-01 | 2cc34a8 | Initial module spec | wWinMain, OnCreate, channel handler, MessageHandler, helpers |
| 2026-12-02 | uncommitted | Comment at OnCreate corrected: Dart opens the dashboard on start of day, not only on tray actions (no behaviour change) | OnCreate |
| 2026-12-02 | uncommitted | New app icon (windows/runner/resources/app_icon.ico, generated by scripts/make-icon.ps1, 16-256 px drawn natively); tray loads the small-icon frame with LoadImage instead of scaling the 32 px one | FlutterWindow::OnCreate |
| 2026-12-02 | uncommitted | Minimized (Win+M) dashboard: prompt restores it into the popup rect unactivated; MainWindow keeps maximized state from WPF_RESTORETOMAXIMIZED | prompt handler, MainWindow |
| 2026-12-02 | uncommitted | `theme` channel method; Win32Window keeps an explicit Light/Dark title-bar choice (SetThemeMode, member UpdateTheme, WM_SETTINGCHANGE ImmersiveColorSet) | channel handler, Win32Window::SetThemeMode, UpdateTheme, MessageHandler |
| 2026-12-02 | uncommitted | Review round 1: System with AppsUseLightTheme missing disables dark mode | UpdateTheme |
