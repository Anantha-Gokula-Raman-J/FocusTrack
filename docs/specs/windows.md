# Windows integration specification
Adapter: lib/platform/windows_desktop.dart; stable channel focustrack/windows.
Outbound: folder(path), open, prompt, dismiss, quit, startup(bool), startupEnabled -> bool, theme("light"|"dark"|"system"; unknown -> system) - sets the title bar dark mode; the runner keeps an explicit choice when Windows colours change. Title bar with System default: dark only when HKCU AppsUseLightTheme reads 0; a missing registry value means light.
Inbound typed events: skip, logNow, open, quit. Unknown events ignored.

Runner owns tray icon/menu, hidden window creation (Dart decides when to open the dashboard, including the once-per-day start of day), close/minimize-to-tray, explicit quit, bottom-right tool window/work-area placement, full dashboard on explicit open, startup registry and legacy cleanup.
Current mutex: Local\FocusTrackActivityTracker; hold the legacy compatibility mutex too (see naming.md). Duplicate interactive launch informs; --startup stays silent.
Keep Dart/native command names compatible; update both together when needed.

Mocked tests prove calls/order only, not placement, taskbar, DPI, registry/sign-in or foreground behavior. Manual monitor/clean-PC matrix is not automated.
