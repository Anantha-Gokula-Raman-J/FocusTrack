# app module spine
Source: lib/app/, lib/main.dart, lib/store.dart | Language: Dart | Commit: 2cc34a8 | Generated: 2026-12-01

## Responsibility
Composition root. Resolves the data directory, runs legacy migration and the initial load, then builds `FocusTrackApp` (theme + either the fatal load page or the workspace shell). Owns no feature behavior.

## Shared types
- `FocusTrackApp` (StatefulWidget) — lib/app/focustrack_app.dart:9; props `store`, `failure`. Its state owns the `ValueNotifier<ThemeMode>` seeded from `store.themeMode` (system on the fatal page) and passes it to `Home`; MaterialApp gets `theme` (light), `darkTheme`, `themeMode`, and `themeAnimationDuration` zero when the platform disables animations.
- `FocusPalette` (ThemeExtension) — lib/app/app_theme.dart:8; tokens ink, paper, surface, rule, muted, marigold, errorRed, onInk (text on ink fills), onMarigold, heat[0..4], softShadow, popupShadow; `FocusPalette.light` (:58, the original values) and `.dark` (:86); read with `context.palette`; `copyWith()` (:116) returns `this` (required override, the app never derives palettes). The old top-level const tokens are gone: widgets never use fixed colours.
- `buildAppTheme([Brightness])` — lib/app/app_theme.dart:207 (light by default; both ThemeData carry the palette as an extension; type roles `display()` Bahnschrift with Segoe UI fallback :154 and `body()` Segoe UI :170 take an optional colour and otherwise inherit the ambient text colour (bodyMedium ink on Material surfaces, onSurface ink in ExpansionTile; dialogTheme.contentTextStyle pinned to body(14) ink), so light mode renders exactly as before; standard visual density, `materialTapTargetSize: padded` so checkboxes and chips keep 48px targets on Windows, 44px controls, 2px focus outline: ink on light surfaces, marigold on ink-filled buttons, heavier ink border on focused checkboxes; see ui.md). Fonts are Windows system fonts, never shipped.
- Compatibility exports: lib/main.dart:4-5 (`FocusTrackApp`, `native`), lib/store.dart:2-4 (store, migration, `dayKey`). Do not remove; tests and older callers import them.

## Submodules
- `bootstrap.md` — entrypoint, data root, migration, load-failure page.

## Cross-module flows
- Launch: `main -> bootstrap -> migrateLegacyData (data) -> FocusTrackStore.load (data) -> runApp(FocusTrackApp) -> Home (presentation)`.

## Calls into
data (FocusTrackStore, migrateLegacyData), presentation (Home), platform (re-export of `native` only).

## History
| Date | Commit | Change |
| --- | --- | --- |
| 2026-12-01 | working tree | Theme replaced by "Day planner" tokens and type roles; fatal load page restyled |
| 2026-12-02 | working tree | Focus outline contrast (ink on light surfaces, marigold only on ink fills); padded tap targets on Windows |
| 2026-12-02 | uncommitted | Spec sync: buildAppTheme line ref :66 -> :70 |
| 2026-12-02 | uncommitted | Light / Dark / System default: FocusPalette ThemeExtension replaces the const tokens; buildAppTheme(Brightness); FocusTrackApp stateful with the theme-mode notifier |
| 2026-12-02 | uncommitted | Review round 1: dialog content style pinned to ink | buildAppTheme |
| 2026-12-04 | uncommitted | Coverage pass: unused segmentedButtonTheme removed (no SegmentedButton in lib/); FocusPalette.copyWith reduced to the parameterless override; bootstrap takes an optional environment map (tests); line refs updated |
