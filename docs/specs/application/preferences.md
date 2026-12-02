# Preferences spec
Source: lib/application/workspace_controller.dart | Language: Dart | Commit: 2cc34a8 | Generated: 2026-12-01

## 1. Overview
Reminder interval (presets 10/30/45/60, custom 1–1440), Windows startup registration and the Appearance theme (Light / Dark / System default). Contract: settings.md.

## 2. APIs and Use Cases
| API | Entry point (file:line) | Use case |
| --- | --- | --- |
| initializeStartup | workspace_controller.dart:240-253 | First-run enable and refresh of an existing registration |
| saveSetting | workspace_controller.dart:378-383 | `save` for Preferences settings (startup, interval, theme): refused while busy (no stale message); on failure also `message(error)` so the error shows once as a snackbar |
| setStartup | workspace_controller.dart:385-389 | Startup switch |
| applyCustomInterval | workspace_controller.dart:410-417 | Validate the custom field, then updateInterval |
| updateInterval | workspace_controller.dart:424-430 | Persist interval and restart the countdown |
| setThemeMode | workspace_controller.dart:393-399 | Persist the theme choice, then update the app theme-mode notifier and the native title bar; snackbar "Theme updated." |
| _syncTitleBar | workspace_controller.dart:402-408 | `WindowsDesktop.setTheme(choice.name)`; errors ignored (cosmetic); also sent once from initialize (:165) |
| themeModeOf / themeChoice | workspace_controller.dart:30, :37 | ThemeChoice -> MaterialApp ThemeMode; stored choice for the selected card |

## 3. Data Flows
- First run: `initialize -> initializeStartup -> WindowsDesktop.startupEnabled -> (enabled) WindowsDesktop.setStartup(true) -> (!startupInitialized) WindowsDesktop.setStartup(true) -> ActivityRepository.markStartupInitialized -> update(startup)`
- Toggle: `PreferencesView switch -> setStartup -> saveSetting(WindowsDesktop.setStartup) -> update(startup = value)`
- Preset: `PreferencesView preset -> updateInterval -> saveSetting(ActivityRepository.setInterval) -> customInterval.text -> message`
- Custom: `PreferencesView Apply -> applyCustomInterval -> (invalid) intervalError | (valid) updateInterval`
- Theme: `PreferencesView Appearance card -> setThemeMode -> saveSetting(ActivityRepository.setThemeMode) -> (ok) themeMode.value = themeModeOf(choice) -> _syncTitleBar -> WindowsDesktop.setTheme -> message("Theme updated.") | (fail) error + snackbar message, notifier and title bar unchanged`
- Start: `initialize -> _syncTitleBar(store.themeMode)` (absent or invalid stored value -> "system")

## 4. Entry Points
| Entry point (method) | Usage summary | Input parameters |
| --- | --- | --- |
| initializeStartup | Errors become the snackbar 'Startup could not be enabled: …' | none |
| setStartup | Switch flips only after native success | value: bool |
| applyCustomInterval | int.tryParse plus 1..1440 check | none (reads `customInterval.text`) |
| updateInterval | Shows 'Check-ins updated. The next one is in N minutes.' | minutes: int |
| setThemeMode | Refused while busy (save); applies only after the write succeeds | choice: ThemeChoice |

## 5. Edge Cases
- Non-integer, zero, negative or >1440 -> `intervalError = 'Enter a value from 1 to 1440.'`, nothing stored (:196-199). The store re-validates (ArgumentError).
- IO failure on interval -> input retained, stored value unchanged (store rollback).
- Setting the interval always resets nextPrompt to now + interval (FocusTrackStore.setInterval).
- Startup registry failure -> native error -> save shows the error, switch unchanged.
- Startup lives in the HKCU Run registry, not in JSON (only the `startupInitialized` flag is stored).
- Theme write failure (locked file) -> store rollback, `error` set, theme-mode notifier and title bar unchanged, old card stays selected. A native `theme` failure (older runner, tests) is swallowed and never fails the change.
- `themeMode` is optional on the controller (tests that host Home without FocusTrackApp): the choice is still persisted.

## 6. History
| Date | Commit | Change | Affected methods |
| --- | --- | --- | --- |
| 2026-12-01 | 2cc34a8 | Initial module spec | initializeStartup, setStartup, applyCustomInterval, updateInterval |
| 2026-12-02 | uncommitted | Line refs refreshed; preset cards (presentation) call updateInterval on every click, selected or not | updateInterval |
| 2026-12-02 | uncommitted | Appearance theme: setThemeMode (persist first, then notifier + native `theme`), startup title-bar sync | setThemeMode, _syncTitleBar, initialize, themeModeOf, themeChoice |
| 2026-12-02 | uncommitted | Review round 1: saveSetting announces setting save failures as a message (Preferences has no inline error); line refs refreshed | saveSetting, setStartup, updateInterval, setThemeMode |
