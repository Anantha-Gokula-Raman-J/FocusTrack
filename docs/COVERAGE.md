# Test coverage

Measured 2026-12-04 on commit `e74f32a` with `flutter test --coverage --no-pub --concurrency=1` and `scripts/coverage.ps1`.

**Line coverage of `lib/` from the unit and widget tests: 99.9 % (2,102 of 2,105 lines).** 27 of 30 files are at 100 %. Files that no test loads still count, so the total isn't flattered.

**107 automated tests:**
- 94 unit and widget tests pass. One more, the demo-video renderer, is skipped unless `DEMO_FRAMES=1`.
- 13 end-to-end journeys run the real app on the Windows embedder.

## How the tests work

The tests act like a user rather than poking at internals. Most pump the real app over a temporary data folder, then type, click, press Enter and Tab, resize the window, and make the data file read-only. Then they check what is on screen and what was saved to disk. Native calls (tray, popup window, startup registry) go through a recorded fake of the `focustrack/windows` channel, so no test touches your real `%APPDATA%` or the registry.

| Suite | Tests | What it proves |
| --- | ---: | --- |
| `test/scenarios_test.dart` | 17 | Press Enter to add a task. Pick an earlier day on Days. A failed save in the checklist, and its retry. Keyboard focus outlines. Days and Preferences fit at window widths 744–1244 px and 100 % / 125 % text. Launch through `bootstrap()` |
| `test/widget_test.dart` | 18 | Storage: atomic saves with rollback, `.bak` recovery, a read-only data file, damaged and legacy JSON, carry-over of unfinished tasks |
| `test/workspace_controller_test.dart` | 16 | Reminders, start of day, popup and tray commands, theme and startup settings, Windows minimizing the window (Win+M) |
| `test/interaction_test.dart` | 13 | Dashboard logging, tasks, the check-in popup and checklist, Days search, snackbar placement, rings and motion |
| `test/journeys_test.dart` | 8 | Delete confirmation, copy formats, Pick a date, Preferences folder and startup, recovery message, popup task chips, the timeline's now marker |
| `test/day_stats_test.dart` | 8 | Streaks, week strip, heatmap levels, time spans |
| `test/app_test.dart` | 7 | `loadApp`: fresh folder, Daymark migration, damaged file → fatal page |
| `test/layout_test.dart` | 5 | Every page at 760×600 and 125 % text in light and dark, plus screenshot rendering |
| `test/report_formatter_test.dart` | 2 | With times, bullets and JSON copy formats |
| `integration_test/app_e2e_test.dart` | 13 | The full app on Windows: first launch of the day, carry-over and migration, Skip and tray, Days, Preferences, dark mode kept after a restart, damaged-file recovery, narrow 760×600 at 125 % text |

## Coverage by area

| Area | Lines | Coverage |
| --- | ---: | ---: |
| `lib/domain` (models, day statistics, report formatting, theme choice) | 103 | 100 % |
| `lib/data` (JSON store, backups, carry-over, Daymark migration) | 179 | 100 % |
| `lib/application` (workspace controller: reminders, start of day, commands) | 214 | 100 % |
| `lib/platform` (Windows method channel) | 17 | 100 % |
| `lib/presentation` (Today, Days, Preferences, popup, checklist, widgets) | 1,408 | 100 % |
| `lib/app` (bootstrap, app composition, theme) | 183 | 98.9 % |
| `lib/main.dart` (process entry point) | 1 | 0 % |
| **Total** | **2,105** | **99.9 %** |

## The 3 uncovered lines

The tests don't fake their way to these three. None of them can be reached from a real scenario in a unit test without reading your real data:

| Line | Why it is not covered |
| --- | --- |
| `lib/main.dart:7` `main()` | The process entry point. Covered by the Windows end-to-end runs, which line coverage does not include. |
| `lib/app/bootstrap.dart:13` `Platform.environment` | Reads the real `%APPDATA%`. The launch test passes a temporary folder instead. |
| `lib/app/app_theme.dart:115` `FocusPalette.copyWith()` | Flutter's `ThemeExtension` requires this override, but neither Flutter nor the app ever calls it. |

## Bugs the tests found

Each fix shipped with a regression test that fails without the fix:

- **Dashboard couldn't reopen after Win+M:** a dashboard minimized by Win+M never reopened from the tray, and due check-ins stopped appearing. Test: `workspace_controller_test.dart` "popup and tray open still reach Windows when frames pause".
- **Read-only backup blocked saving:** a read-only `.bak` file stopped every later save.
- **Snackbar covered Log now:** the confirmation snackbar covered the rail's **Log now** button for about 4 s, and messages piled up. Test: `interaction_test.dart` "Confirmation snackbar never covers Log now", run at 1280×900 and 760×600.
- **Days search outlived its box:** going back to Days showed a filtered timeline under an empty search box. Test: `interaction_test.dart` "Days search keeps its text and filter after leaving the page".

The 2026-12-04 scenario pass found no new bugs. It removed code no user can reach:
- an unused segmented-button theme;
- the unused `copyWith` parameters;
- a pass-through helper;
- two narrow layouts that the window's minimum size rules out.

## Run it yourself

~~~powershell
flutter test --coverage --no-pub --concurrency=1   # writes coverage/lcov.info
.\scripts\coverage.ps1 -Check                      # per-file table; fails below 90 % (domain/data/application) or 80 % (presentation)
.\scripts\verify.ps1 -E2E                          # format, analyzer, architecture guard, all tests, end-to-end journeys
~~~

`scripts/coverage.ps1` needs no lcov tools. The full history of each test pass is in [validation.md](validation.md).
