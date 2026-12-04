# Bootstrap spec
Source: lib/app/bootstrap.dart, lib/app/focustrack_app.dart, lib/main.dart | Language: Dart | Commit: 2cc34a8 | Generated: 2026-12-01

## 1. Overview
Starts Flutter, chooses `%APPDATA%\FocusTrack` (or the working directory when APPDATA is absent), migrates Daymark data, loads JSON, and renders either the fatal "Unable to load your data" page or the workspace. Depends on data and presentation. Contracts: storage.md, naming.md.

## 2. APIs and Use Cases
| API | Entry point (file:line) | Use case |
| --- | --- | --- |
| main | lib/main.dart:7 | Process entry; delegates to bootstrap |
| bootstrap | lib/app/bootstrap.dart:11-16 | `bootstrap([Map<String, String>? environment])`: resolve the data root from `(environment ?? Platform.environment)['APPDATA']`, runApp(await loadApp(root)); main passes nothing |
| loadApp | lib/app/bootstrap.dart:21-32 | Migrate + load under a given root; returns FocusTrackApp with `failure` set on error (used by bootstrap, test/app_test.dart and the end-to-end tests with temp roots) |
| FocusTrackApp.build | lib/app/focustrack_app.dart:37 | ValueListenableBuilder on the theme-mode notifier -> MaterialApp(theme, darkTheme, themeMode); fatal page `_LoadFailure` (:61, ruled surface panel, heading "Your data didn’t open", selectable failure text, "Open data folder"; follows the system theme) when `failure != null`, else `Home(store, themeMode)` |

## 3. Data Flows
- Normal launch: `main -> bootstrap -> loadApp(root) -> migrateLegacyData -> FocusTrackStore.load -> FocusTrackApp (themeMode = store.themeMode) -> Home`
- Theme change: `WorkspaceController.setThemeMode -> themeMode.value -> FocusTrackApp rebuilds MaterialApp.themeMode` (System default follows platformBrightness live)
- Load failure: `bootstrap -> loadApp -> FocusTrackStore.load (throws) -> failure = 'Unable to load your data. …' -> FocusTrackApp.build (fatal page)`
- Backup recovery: `bootstrap -> loadApp -> FocusTrackStore.load (sets recoveryMessage) -> Home -> WorkspaceController.initialize (post-frame message)`

## 4. Entry Points
| Entry point (method) | Usage summary | Input parameters |
| --- | --- | --- |
| main | Flutter entry, returns the bootstrap future | none |
| bootstrap | Resolves APPDATA and runs the app | optional environment map (tests); default Platform.environment APPDATA |
| loadApp | Builds store and app; catches migration/load errors into `failure` | root: Directory |
| FocusTrackApp.build | Chooses fatal page vs Home; applies the theme mode | store: FocusTrackStore, failure: String? |

## 5. Edge Cases
- APPDATA missing -> uses Directory.current (bootstrap.dart:13-14).
- Migration or load throws -> app still starts with a visible failure page; no data is replaced (bootstrap.dart:25-30).
- The data dir is joined with a hard-coded `\\` (bootstrap.dart:22) while the store uses Platform.pathSeparator: Windows-only assumption.
- Fatal page visibility under a hidden `--startup` launch is a manual check (storage.md).
- main.dart must stay a tiny entrypoint (<30 lines, no class/Widget/Timer) — enforced by scripts/check-architecture.ps1.
- Tests never read the real %APPDATA%: they call `loadApp(tempRoot)` or `bootstrap({'APPDATA': tempDir})` (test/scenarios_test.dart "Launch through bootstrap() over a temporary APPDATA"). Uncovered by design: the `Platform.environment` default (bootstrap.dart:13) and main.dart:7; the Directory.current fallback is not exercised (it would write into the working directory).

## 6. History
| Date | Commit | Change | Affected methods |
| --- | --- | --- | --- |
| 2026-12-01 | 2cc34a8 | Initial module spec | main, bootstrap, FocusTrackApp.build |
| 2026-12-01 | working tree | Fatal load page adopts the "Day planner" tokens (scrolls when small) | FocusTrackApp.build |
| 2026-12-02 | uncommitted | Round 4 (E2E and coverage): `loadApp(root)` extracted from bootstrap so startup can be tested over temp roots; no behaviour change | bootstrap, loadApp |
| 2026-12-02 | uncommitted | FocusTrackApp becomes stateful: owns the theme-mode notifier (Light / Dark / System default), light + dark themes; fatal page follows the system | FocusTrackApp.build |
| 2026-12-04 | uncommitted | Coverage pass: `bootstrap([environment])` seam so a widget test launches through bootstrap over a temp APPDATA; main still calls `bootstrap()`; no behaviour change | bootstrap |
