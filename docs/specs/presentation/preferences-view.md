# Preferences view spec
Source: lib/presentation/preferences_view.dart | Language: Dart | Commit: 2cc34a8 | Generated: 2026-12-01

## 1. Overview
Page 2: header, preview-popup button, startup switch, data-folder button, interval presets and custom field. Shows the app version label `FocusTrack 1.2.2  •  Windows  •  Offline` (preferences_view.dart:175; must change with pubspec on releases, see release.md). Contracts: settings.md, ui.md (custom field + Apply aligned at 48px).

## 2. APIs and Use Cases
| API | Entry point (file:line) | Use case |
| --- | --- | --- |
| PreferencesView.preferenceHeader | preferences_view.dart:15 | Header card |
| PreferencesView.settings | preferences_view.dart:78 | Preview (:96 -> showPrompt), startup switch (:120 -> setStartup), folder (:146 -> openFolder) |
| PreferencesView.intervalSettings | preferences_view.dart:181 | Presets (:204 -> updateInterval), Apply (:237 -> applyCustomInterval) |

## 3. Data Flows
- Preview: `PreferencesView.settings -> WorkspaceController.showPrompt`
- Startup: `PreferencesView.settings -> WorkspaceController.setStartup -> WindowsDesktop.setStartup`
- Preset: `PreferencesView.intervalSettings -> WorkspaceController.updateInterval -> ActivityRepository.setInterval`
- Custom: `PreferencesView.intervalSettings -> WorkspaceController.applyCustomInterval -> updateInterval`

## 4. Entry Points
| Entry point (method) | Usage summary | Input parameters |
| --- | --- | --- |
| PreferencesView.preferenceHeader | Header | context (plus layout args) |
| PreferencesView.settings | Settings section | context |
| PreferencesView.intervalSettings | Interval section, digits-only field | context |

## 5. Edge Cases
- All actions disabled while busy.
- Invalid custom value shows `intervalError` under the field; stored value unchanged.
- Increased text size wraps controls (layout_test.dart).

## 6. History
| Date | Commit | Change | Affected methods |
| --- | --- | --- | --- |
| 2026-12-01 | 2cc34a8 | Initial module spec | preferenceHeader, settings, intervalSettings |
