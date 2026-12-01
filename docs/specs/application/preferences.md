# Preferences spec
Source: lib/application/workspace_controller.dart | Language: Dart | Commit: 2cc34a8 | Generated: 2026-12-01

## 1. Overview
Reminder interval (presets 10/30/45/60, custom 1–1440) and Windows startup registration. Contract: settings.md.

## 2. APIs and Use Cases
| API | Entry point (file:line) | Use case |
| --- | --- | --- |
| initializeStartup | workspace_controller.dart:81-94 | First-run enable and refresh of an existing registration |
| setStartup | workspace_controller.dart:188-192 | Startup switch |
| applyCustomInterval | workspace_controller.dart:194-201 | Validate the custom field, then updateInterval |
| updateInterval | workspace_controller.dart:208-214 | Persist interval and restart the countdown |

## 3. Data Flows
- First run: `initialize -> initializeStartup -> WindowsDesktop.startupEnabled -> (enabled) WindowsDesktop.setStartup(true) -> (!startupInitialized) WindowsDesktop.setStartup(true) -> ActivityRepository.markStartupInitialized -> update(startup)`
- Toggle: `PreferencesView switch -> setStartup -> save(WindowsDesktop.setStartup) -> update(startup = value)`
- Preset: `PreferencesView preset -> updateInterval -> save(ActivityRepository.setInterval) -> customInterval.text -> message`
- Custom: `PreferencesView Apply -> applyCustomInterval -> (invalid) intervalError | (valid) updateInterval`

## 4. Entry Points
| Entry point (method) | Usage summary | Input parameters |
| --- | --- | --- |
| initializeStartup | Errors become the snackbar 'Startup could not be enabled: …' | none |
| setStartup | Switch flips only after native success | value: bool |
| applyCustomInterval | int.tryParse plus 1..1440 check | none (reads `customInterval.text`) |
| updateInterval | Shows 'Check-ins updated. The next one is in N minutes.' | minutes: int |

## 5. Edge Cases
- Non-integer, zero, negative or >1440 -> `intervalError = 'Enter a value from 1 to 1440.'`, nothing stored (:196-199). The store re-validates (ArgumentError).
- IO failure on interval -> input retained, stored value unchanged (store rollback).
- Setting the interval always resets nextPrompt to now + interval (FocusTrackStore.setInterval).
- Startup registry failure -> native error -> save shows the error, switch unchanged.
- Startup lives in the HKCU Run registry, not in JSON (only the `startupInitialized` flag is stored).

## 6. History
| Date | Commit | Change | Affected methods |
| --- | --- | --- | --- |
| 2026-12-01 | 2cc34a8 | Initial module spec | initializeStartup, setStartup, applyCustomInterval, updateInterval |
