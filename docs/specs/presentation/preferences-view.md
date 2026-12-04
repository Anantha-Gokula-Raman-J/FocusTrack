# Preferences view spec
Source: lib/presentation/preferences_view.dart, lib/presentation/popup_preview.dart | Language: Dart | Commit: 2cc34a8 (+ working tree) | Generated: 2026-12-01

## 1. Overview
Page 2: "Preferences" heading and five cards, each with a tonal leading icon, laid out in two top-aligned columns (24px gap) when the page (LayoutBuilder, not the window) is at least 960px wide — left: Check-ins, Appearance; right: Start with Windows, Your data, preview — and in one full-width column below 960px (same order); no 760px cap. Cards: "Check-ins" (interval summary, four selectable preset cards — icon, "10 min" / "30 min" / "45 min" / "1 hour", "about N check-ins in an 8-hour day" — then custom minutes + "Apply interval" aligned at 48px), "Appearance" (Light / Dark / System default option cards in the preset-card style, each with a two-tone palette swatch; "Follows Windows" under System default; always three across: the layout breakpoints keep the card at least 418px wide at every width the window allows), "Start with Windows" (switch), "Your data" (privacy line, selectable JSON path, "Open data folder"), "Preview the check-in popup" (a live, non-interactive miniature of the popup at 460x380 scaled to 230px wide, showing the current time and today’s open tasks in the current effective theme, beside the "Preview check-in" button). Then the version label (full width below the columns) `FocusTrack 1.3.0  •  Windows  •  Offline` (must change with pubspec on releases, see release.md). Contracts: settings.md, ui.md.

## 2. APIs and Use Cases
| API | Entry point (file:line) | Use case |
| --- | --- | --- |
| PreferencesView.section | preferences_view.dart:32 | Card: icon badge, heading, description, optional trailing control (wraps under text <480px), children |
| PreferencesView.settings | preferences_view.dart:104 | Builds the five cards; LayoutBuilder: >= `twoColumnWidth` (960, :23) two Expanded columns (keys `preferences-two-columns`, `preferences-left`, `preferences-right`), else one column; startup switch -> setStartup, folder -> openFolder, version line; no errorView (setting failures arrive as a snackbar) |
| PreferencesView.previewRow | preferences_view.dart:224 | PopupPreview + note + "Preview check-in" -> showPrompt (stacked <520px) |
| PreferencesView.intervalSettings | preferences_view.dart:266 | Preset cards (4 columns ≥600, else 2), custom field (key `custom-interval`) + Apply -> applyCustomInterval |
| PreferencesView.presetCard | preferences_view.dart:347 | optionCard for one preset; tap -> updateInterval(minutes) (also on the selected card: restarts the countdown); `checkInsPerDay` (domain) |
| PreferencesView.appearanceSettings | preferences_view.dart:364 | Light / Dark / System default optionCards (keys `theme-light`, `theme-dark`, `theme-system`), selected = `model.themeChoice`; tap on another card -> setThemeMode; always three across (IntrinsicHeight row; the layout breakpoints keep the card at least 418px wide at every width the window allows, so the stacked <400 branch was removed) |
| PreferencesView.optionCard -> OptionCard / _swatch | preferences_view.dart:430, :457-580, :582 | Shared selectable card (StatefulWidget tracking focus and hover via InkWell onFocusChange/onHover): selected = ink 2px border, tonal fill, check icon; focus = border +1px in ink (unselected 2px, selected 3px; padding shrinks so border+padding stays 15px) plus a 2px ink ring 4px outside (key `option-card-focus-ring`); hover = muted border and a 5% ink tint; disabled (onTap null, busy) = 55% opacity and Semantics enabled: false; optional two-tone swatch |
| PopupPreview.build | popup_preview.dart:18 | popupFrame/popupHeader at 460x380 in FittedBox; IgnorePointer + ExcludeFocus + one semantics label; no text scaling inside; up to 3 open-task chips; button look-alikes |

## 3. Data Flows
- Preview: `PreferencesView.previewRow -> WorkspaceController.showPrompt`
- Startup: `PreferencesView.settings -> WorkspaceController.setStartup -> WindowsDesktop.setStartup`
- Theme: `PreferencesView.appearanceSettings -> WorkspaceController.setThemeMode -> save(ActivityRepository.setThemeMode) -> themeMode notifier (FocusTrackApp MaterialApp.themeMode) -> WindowsDesktop.setTheme`
- Preset: `PreferencesView.presetCard -> WorkspaceController.updateInterval -> ActivityRepository.setInterval`
- Custom: `PreferencesView.intervalSettings -> WorkspaceController.applyCustomInterval -> updateInterval`
- Miniature: `PopupPreview -> WorkspaceController.todayTasks (open only)`, current time via popupHeader

## 4. Entry Points
| Entry point (method) | Usage summary | Input parameters |
| --- | --- | --- |
| PreferencesView.section | Card layout | icon, title, description, trailing?, children |
| PreferencesView.settings | Page body | context |
| PreferencesView.intervalSettings / presetCard | Interval controls | context / context, minutes, icon, current |
| PreferencesView.appearanceSettings / optionCard | Appearance controls | context / context, selected, icon, title, detail, onTap, swatch? |
| PopupPreview | Live miniature | model, width = 230 |

## 5. Edge Cases
- All actions disabled while busy (preset and Appearance cards get `onTap: null`).
- Appearance: tapping the already-selected card does nothing; a failed theme write leaves the old card selected. Preferences has no inline errorView: theme, preset/custom interval and startup save failures are announced once as a snackbar over the page column (WorkspaceController.saveSetting), so the error is inside the viewport wherever the user scrolled (interaction_test 'A failed theme save is announced inside the 760x600 viewport').
- Two columns need page width ≥ 960 (a 1280px window gives about 996px); at 760x600 with 125% text everything is one column with no overflow (layout_test, both themes).
- A custom value that is not a preset leaves no card selected. Clicking the selected card re-applies it and restarts the countdown (test 'Compact popup validates empty input and skips without logging'); a preset card applies its interval (test 'Rich dashboard widgets navigate, prompt and prefill').
- Selected card border is 2px with 1px less padding, so selecting does not shift its content.
- The miniature never takes focus, input or a second TextField (the real popup's field uses the shared `promptNote` controller and autofocus).
- Invalid custom value shows `intervalError` under the field; stored value unchanged.
- Cards are ≥ 44px tall; field and Apply are 48px. Increased text size wraps controls (renders preferences, preferences-preview, preferences-narrow).
- Option and preset cards draw their own keyboard focus (the InkWell overlay is hidden under the opaque card fill): ink is >= 13:1 against the card and page in both themes (interaction_test "Option cards show focus, hover and disabled states").

## 6. History
| Date | Commit | Change | Affected methods |
| --- | --- | --- | --- |
| 2026-12-01 | 2cc34a8 | Initial module spec | preferenceHeader, settings, intervalSettings |
| 2026-12-01 | working tree | "Day planner" redesign: preferenceHeader replaced by section; SegmentedButton presets ("10 min" … "1 hour"); "Preview check-in"; sections reordered per brief | section, settings, intervalSettings |
| 2026-12-02 | uncommitted | Review round 2: re-clicking the selected preset restarts the countdown again | intervalSettings |
| 2026-12-02 | uncommitted | Rich pass: sections become cards with icons; SegmentedButton replaced by preset cards with check-ins per 8-hour day; live PopupPreview (new file) beside "Preview check-in" | section, settings, previewRow, intervalSettings, presetCard, PopupPreview |
| 2026-12-02 | uncommitted | Version label 1.3.0 (release bump with pubspec 1.3.0+6) | build |
| 2026-12-02 | uncommitted | Wide Preferences (two columns ≥960px page width, no 760 cap) and Appearance card (Light / Dark / System default); presetCard built on the shared optionCard; colours from the theme palette (context.palette); PopupPreview shadow/button colours from the palette | settings, section, previewRow, presetCard, appearanceSettings, optionCard, PopupPreview |
| 2026-12-02 | uncommitted | Review round 1: OptionCard draws focus (border + outer ring), hover and disabled states; errorView removed from Preferences (setting failures shown once as a snackbar) | optionCard, OptionCard, settings |
| 2026-12-04 | uncommitted | Coverage pass: Appearance stacked (<400px) branch removed as unreachable (two-column page ≥960 gives each column (960-24)/2 = 468px, minus 2x(24 padding + 1 border) = 418px); test "Days and Preferences fit at …x600, text 1.0/1.25" (test/scenarios_test.dart) | appearanceSettings |
| 2026-12-04 | uncommitted | Review fix round 1: line refs optionCard :430, OptionCard :457-580, _swatch :582; width wording credits the layout breakpoints | optionCard, OptionCard, appearanceSettings |
