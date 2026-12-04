# Architecture and source map

Read product.md first, then select the relevant feature spec before mapped code. For method-level entry points and call chains of each layer, use the module specs listed in index.md (one folder per layer below).

| Task | Spec | Primary source | Regression evidence |
| --- | --- | --- | --- |
| Boot/data-load failure | storage.md | lib/app/bootstrap.dart (loadApp), focustrack_app.dart | widget_test.dart, app_test.dart, scenarios_test.dart (bootstrap over temp APPDATA), app_e2e_test.dart; manual corrupt startup |
| Theme/spacing, motion, dark theme | ui.md | lib/app/app_theme.dart (FocusPalette), focustrack_app.dart (themeMode notifier), lib/presentation/components.dart, motion.dart | layout_test.dart, interaction_test.dart, journeys_test.dart, scenarios_test.dart (keyboard focus outlines) |
| Reminder/popup transition, start of day | prompts.md | lib/application/workspace_controller.dart, lib/presentation/activity_prompt.dart, task_review.dart, popup_preview.dart | interaction_test.dart, workspace_controller_test.dart, integration_test/app_e2e_test.dart |
| To-do list, day-wise tasks, carry-over | prompts.md | lib/presentation/todo_panel.dart, application/workspace_controller.dart, data/activity_store.dart (rollover, startDay), domain/activity_repository.dart | widget_test.dart, interaction_test.dart, workspace_controller_test.dart, scenarios_test.dart (Enter adds a task, checklist save failure), app_e2e_test.dart |
| Dashboard widgets (glance rings, week strip, timeline, heatmap, day summary) | ui.md | lib/domain/day_stats.dart, lib/presentation/glance_widgets.dart, week_strip.dart, month_heatmap.dart, day_summary.dart, day_timeline.dart, overview_view.dart | day_stats_test.dart, interaction_test.dart, layout_test.dart, journeys_test.dart, scenarios_test.dart (day summary at minimum widths) |
| Intervals/preferences, theme choice | settings.md | lib/presentation/preferences_view.dart, popup_preview.dart, application/workspace_controller.dart, domain/theme_choice.dart, data/activity_store.dart (themeMode) | interaction_test.dart, journeys_test.dart, scenarios_test.dart (Appearance cards at minimum widths), widget_test.dart, workspace_controller_test.dart, app_e2e_test.dart |
| Reports/copy | reports.md | lib/presentation/reports_view.dart, month_heatmap.dart, day_summary.dart, lib/domain/report_formatter.dart | report_formatter_test.dart, journeys_test.dart, scenarios_test.dart (pick an earlier day) |
| JSON/backup/migration | storage.md | lib/data/activity_store.dart, legacy_migration.dart | widget_test.dart, workspace_controller_test.dart |
| Tray/startup/window/quit | windows.md | lib/platform/windows_desktop.dart (setTheme), windows/runner/flutter_window.cpp (theme), win32_window.cpp/.h (SetThemeMode, UpdateTheme, WM_SETTINGCHANGE), main.cpp | app_test.dart (method names), app_e2e_test.dart (mocked channel) + manual Windows |
| Verification tooling (E2E, coverage) | verification.md | scripts/verify.ps1, e2e.ps1, coverage.ps1, flutter-environment.ps1 | integration_test/app_e2e_test.dart, app_test.dart; coverage.ps1 -Check |
| Packaging | release.md | scripts/package-windows.ps1, packaging/, windows/runner/Runner.rc | verify.ps1 -Build; extracted hashes |

## Layer boundaries
- main.dart: entrypoint plus compatibility exports only.
- app: bootstrap, theme, error page and workspace composition.
- presentation: StatelessWidget feature classes and shared display helpers. Workspace shell owns controller lifecycle and snackbar callbacks. No raw JSON mutation or method-channel strings.
- application/WorkspaceController: ChangeNotifier owning transient UI state, input controllers, timer, busy guard, activity/task/settings commands, clipboard and popup transitions. Accepts ActivityRepository and WindowsDesktop; never retains a BuildContext.
- domain: immutable ActivityEntry/TodoItem, ActivityRepository contract, date labels, ReportFormatter and pure day_stats. No Flutter, filesystem or native dependencies.
- data/FocusTrackStore: implements ActivityRepository using version-1 JSON, serialized writes and rollback. Mutable maps remain for compatibility/legacy fixtures; new application code must use the typed interface.
- platform/WindowsDesktop: typed commands/events translated to the stable focustrack/windows channel.
- windows/runner: Win32 behavior; Dart does not reposition windows.

Dependencies: presentation -> application -> domain contract; application -> platform adapter; data -> domain; app composes the layers. Feature widgets receive the same controller from the shell, which rebuilds on notifications. One controller/timer per shell; dispose inputs/timer/channel handler.

Compatibility: lib/store.dart re-exports relocated repository/migration/date key; lib/main.dart re-exports FocusTrackApp/native for existing callers. Package focustrack, FocusTrack classes, focustrack/windows channel and current mutex use the current name. Only isolated upgrade identifiers retain old names; see naming.md.

Prefer classes with real responsibilities. Keep formatting pure, disk operations in repository and workflows in controller. Update this map when files move. Do not use part files/state mixins to spread one hidden global class across files.

Spec sync 2026-12-02: rows above now include day_stats.dart, glance_widgets.dart, week_strip.dart, month_heatmap.dart, day_summary.dart, day_timeline.dart, popup_preview.dart, motion.dart, integration_test/app_e2e_test.dart, test/app_test.dart, test/journeys_test.dart, test/day_stats_test.dart, scripts/e2e.ps1 and scripts/coverage.ps1.
