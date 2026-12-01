# app module spine
Source: lib/app/, lib/main.dart, lib/store.dart | Language: Dart | Commit: 2cc34a8 | Generated: 2026-12-01

## Responsibility
Composition root. Resolves the data directory, runs legacy migration and the initial load, then builds `FocusTrackApp` (theme + either the fatal load page or the workspace shell). Owns no feature behavior.

## Shared types
- `FocusTrackApp` (StatelessWidget) — lib/app/focustrack_app.dart:8; props `store`, `failure`.
- `buildAppTheme()` — lib/app/app_theme.dart:8 (Segoe UI, green/neutral Material 3; see ui.md).
- Compatibility exports: lib/main.dart:4-5 (`FocusTrackApp`, `native`), lib/store.dart:2-4 (store, migration, `dayKey`). Do not remove; tests and older callers import them.

## Submodules
- `bootstrap.md` — entrypoint, data root, migration, load-failure page.

## Cross-module flows
- Launch: `main -> bootstrap -> migrateLegacyData (data) -> FocusTrackStore.load (data) -> runApp(FocusTrackApp) -> Home (presentation)`.

## Calls into
data (FocusTrackStore, migrateLegacyData), presentation (Home), platform (re-export of `native` only).
