<p align="center"><img src="docs/images/icon.png" width="96" alt="FocusTrack icon"></p>

# FocusTrack

[![Latest release](https://img.shields.io/github/v/release/Anantha-Gokula-Raman-J/FocusTrack?label=release&color=E8A317)](https://github.com/Anantha-Gokula-Raman-J/FocusTrack/releases/latest)
[![License: MIT](https://img.shields.io/badge/license-MIT-2F7D32)](LICENSE)
![Platform: Windows x64](https://img.shields.io/badge/platform-Windows%20x64-0B5CAD)
![Flutter 3.47](https://img.shields.io/badge/Flutter-3.47-02569B?logo=flutter&logoColor=white)
[![Line coverage 99.9%](https://img.shields.io/badge/coverage-99.9%25-brightgreen)](docs/COVERAGE.md)
[![Tests 107 passing](https://img.shields.io/badge/tests-107%20passing-brightgreen)](docs/COVERAGE.md)

**Plan your day, remember your work — one quick check-in at a time.**

FocusTrack is a free, open-source Windows desktop app for planning your day and capturing what you actually worked on. It opens each morning on today's to-do list, carries unfinished tasks forward, prompts you at an interval you choose, and turns your notes into a daily summary you can copy into a stand-up update, work journal, or status report.

No account. No cloud sync. No activity monitoring. Your notes stay on your computer.

**[⬇ Download FocusTrack 1.3.0 for Windows (x64 ZIP)](https://github.com/Anantha-Gokula-Raman-J/FocusTrack/releases/download/v1.3.0/FocusTrack-1.3.0-Windows-x64.zip)** · [SHA-256](https://github.com/Anantha-Gokula-Raman-J/FocusTrack/releases/download/v1.3.0/FocusTrack-1.3.0-SHA256.txt) · [All releases](https://github.com/Anantha-Gokula-Raman-J/FocusTrack/releases)

![FocusTrack Today dashboard with sample tasks and notes](docs/images/overview.png)

## See it in action

A 75-second tour of every feature, rendered from the app itself with fictional sample data:

![FocusTrack demo: plan the day, check in, review days, preferences and dark mode](docs/media/focustrack-demo.gif)

🔊 [Watch the full-quality MP4 with voice-over](docs/media/focustrack-demo.mp4) (the GIF above is silent).

## Why use it?

Busy days rarely follow a single task list. You might review a document, help a colleague, resolve a blocker, join a meeting, and return to your own work—all before lunch. By evening, useful details are easy to forget.

FocusTrack gives you a small moment to record them while they are fresh. It can help:

- **Team leads and managers** remember decisions, reviews, mentoring, and follow-ups.
- **Engineers and designers** capture progress, investigation, and collaboration.
- **Freelancers and students** keep a lightweight record of daily accomplishments.
- **Anyone switching between tasks** write an end-of-day update without reconstructing the whole day.

This is a manual work journal—not an automatic time tracker, timesheet, or employee-monitoring tool.

## A simple daily routine

1. **Plan the morning.** The first time FocusTrack runs each day—at sign-in, launch, or wake from sleep—it opens on **Today**. Yesterday's unfinished tasks are already there, marked with the day they came from. Add what else you plan to do.
2. **Check in.** When the bottom-right popup appears, write a short note (or tap a task chip to start from it) and choose **Log**.
3. **Tick things off.** The checklist that follows lets you complete tasks right away.
4. **Share your day.** Open **Days**, pick a date on the calendar, and copy your notes with times, as bullets, or as JSON.

**Skip** or close the popup to dismiss a check-in without saving. Closing the main window keeps FocusTrack running in the tray; use **Quit** in the tray menu to exit.

## Features

- **Day-wise to-do lists:** each day has its own list. Unfinished tasks move to today automatically (earlier days keep what you finished), tagged "from Tue 1 Dec".
- **Start of day:** the dashboard—not a check-in—greets you the first time each day so you can plan.
- **Today at a glance:** progress ring for tasks, countdown ring for the next check-in, notes-per-day sparkline, this week's strip, and a timeline of today's notes with a live "now" marker.
- **Compact check-ins:** a small popup above the taskbar with task shortcuts, then your checklist.
- **Customizable reminders:** 10, 30, 45, or 60 minutes, or any interval from 1 to 1440 minutes. Default: one hour.
- **Days:** a month heatmap, recent days, per-day summary cards, search, and three copy formats (with times, bullets, JSON).
- **Light, dark, or system theme:** follows Windows live, title bar included.
- **Offline storage:** one local JSON file, a previous-save backup, and recovery handling.
- **Tray and startup support:** starts quietly when you sign in to Windows.
- **Responsive and accessible:** layouts tested from 760px wide and at 125% text, visible keyboard focus, reduced motion respected.

## Screenshots

These images are rendered from the app's widget tests using **fictional sample data**. Native window frames and taskbar placement depend on your Windows setup.

### A quick check-in, then your checklist

| Capture your current work | Tick off what you finished |
| --- | --- |
| ![Check-in popup](docs/images/activity-popup.png) | ![Checklist popup](docs/images/checklist-popup.png) |

### Any day, ready to share

![Days: month heatmap, summary cards, timeline and copy options](docs/images/reports.png)

### Your rhythm, your look

![Preferences: check-in interval, appearance, startup, data and popup preview](docs/images/preferences.png)

### Dark mode

| Today | Check-in |
| --- | --- |
| ![Today in dark mode](docs/images/overview-dark.png) | ![Check-in popup in dark mode](docs/images/activity-popup-dark.png) |

![Preferences in dark mode](docs/images/preferences-dark.png)

## Download and run

1. **[Download the ZIP](https://github.com/Anantha-Gokula-Raman-J/FocusTrack/releases/download/v1.3.0/FocusTrack-1.3.0-Windows-x64.zip)** (Windows 10/11 x64). Optionally compare its hash with [FocusTrack-1.3.0-SHA256.txt](https://github.com/Anantha-Gokula-Raman-J/FocusTrack/releases/download/v1.3.0/FocusTrack-1.3.0-SHA256.txt).
2. Extract **the entire folder** to a location you will keep.
3. Run **focustrack.exe**.
4. Find FocusTrack's icon (navy tile, white ring, orange dot) in the tray/hidden icons to open the dashboard.

Flutter and Visual Studio are **not needed to use a packaged release**. Keep all DLLs and the data folder beside the executable. Builds are currently unsigned.

**Upgrading from 1.2.x:** quit the older instance from its tray menu, then launch the new one. Your notes and settings are kept; your old global to-do list moves into today's list the first time 1.3.0 runs. If you move the extracted folder, launch FocusTrack again so an enabled startup entry can refresh its path.

## Privacy and your data

FocusTrack does not capture screenshots, inspect other apps, track keystrokes, or send activities to a server. You enter each note yourself.

Data is stored at:

~~~text
%APPDATA%\FocusTrack\focustrack.json
~~~

Open the data folder from **Preferences**. Notes, day-wise tasks, reminder and theme settings, and the next reminder time live in this file. A .bak file holds the previous saved version.

The JSON is **not encrypted**. Anyone with access to your Windows user files may be able to read it. Avoid recording passwords or confidential information you are not allowed to store locally. Back up important data separately.

Older Daymark data is copied into FocusTrack on first migration when no current data exists; originals are preserved.

## Build from source

### Prerequisites

- Windows 10/11 **x64**.
- Git.
- Flutter on PATH, with Dart **3.13.5 or newer, below 4.0**, matching pubspec.yaml. The current release was built with **Flutter 3.47.7**.
- **Visual Studio** with **Desktop development with C++**, CMake tools, and a Windows SDK. Visual Studio Code alone does not provide the native compiler.

Follow Flutter's [official Windows setup guide](https://docs.flutter.dev/platform-integration/windows/setup), then check:

~~~powershell
flutter doctor -v
flutter devices
~~~

### Clone, test, and build

~~~powershell
git clone https://github.com/Anantha-Gokula-Raman-J/FocusTrack.git
cd FocusTrack
flutter pub get
flutter analyze
flutter test --concurrency=1
flutter build windows --release --no-tree-shake-icons
~~~

The executable is created at:

~~~text
build\windows\x64\runner\Release\focustrack.exe
~~~

Run **Launch FocusTrack.cmd** from the repository after building. The app starts in the tray by design (the first run each day opens the dashboard).

Dependencies and the build toolchain may need internet during setup. The application itself runs offline.

## Tests

**107 automated tests:** 94 unit and widget tests, plus 13 end-to-end journeys on the real Windows embedder. The unit and widget tests alone give **99.9 % line coverage** (2,102 of 2,105 lines), and 27 of 30 files are at 100 %. The [coverage report](docs/COVERAGE.md) lists every suite, the bugs the tests found, and why each of the 3 remaining lines can't be reached from a real scenario.

The tests act like a user rather than poking at internals. Most run the real app over a temporary data folder and checks what is on screen and what is saved to disk. They cover:

- planning a day: adding tasks with Enter or **Add**, ticking them off, and carrying unfinished tasks to the next day;
- check-ins: the popup, task chips, **Log**, **Skip**, the checklist, and the tray;
- **Days**: the heatmap, the week strip, picking any day, search, and all three copy formats;
- **Preferences**: interval presets and custom intervals, start with Windows, the data folder, and the Light, Dark and System themes;
- damaged and legacy files: backup recovery, Daymark migration, and a read-only data file with its retry;
- every page at the 760×600 minimum window and at 125 % text, plus Tab focus outlines;
- Windows quirks: a window minimized with Win+M, and the first launch of a new day.

| Area | Coverage |
| --- | ---: |
| `lib/domain`, `lib/data`, `lib/application`, `lib/platform` | 100 % |
| `lib/presentation` (Today, Days, Preferences, popup, checklist) | 100 % |
| `lib/app` (bootstrap, theme) | 98.9 % |

Not covered on purpose: `main()` (the process entry point, run by the end-to-end journeys), the real `%APPDATA%` lookup, and a `copyWith` override that Flutter requires but never calls.

~~~powershell
flutter test --coverage --no-pub --concurrency=1
.\scripts\coverage.ps1 -Check
~~~

## Development checks

Before changing code, read [AGENTS.md](AGENTS.md) and the [specification index](docs/specs/index.md). The [architecture map](docs/specs/architecture.md) maps features to source and tests.

~~~powershell
.\scripts\context.ps1 -Task reports
.\scripts\verify.ps1          # architecture, naming, format, analysis, unit/widget tests
.\scripts\verify.ps1 -E2E     # plus end-to-end journeys on the Windows embedder
.\scripts\verify.ps1 -Build   # plus a Windows Release build
.\scripts\coverage.ps1        # line coverage report and targets
~~~

Scripts find Flutter through PATH or FLUTTER_ROOT, or an explicit **-FlutterSdk** parameter. See [verification notes](docs/specs/verification.md) for the optional JIT analyzer fallback used in restricted environments.

### Regenerate screenshots and the demo video

~~~powershell
$env:UI_SCREENSHOTS = '1'
flutter test test/layout_test.dart --concurrency=1
Remove-Item Env:UI_SCREENSHOTS
.\scripts\demo-video.ps1      # renders docs/media/focustrack-demo.mp4 (with voice-over) and .gif (needs ffmpeg)
.\scripts\demo-voiceover.ps1  # re-voices the MP4 after editing docs/media/demo-narration.txt
~~~

Screenshots go to work/screenshots. Review them before copying selected images to docs/images. Never use personal activity data in public screenshots or videos.

### Regenerate the app icon

~~~powershell
.\scripts\make-icon.ps1 -Out windows\runner\resources\app_icon.ico
~~~

## Project structure

~~~text
lib/
  main.dart         Entry point
  app/              Bootstrap, app composition, light/dark theme
  application/      Workflow controller, reminders, start of day, commands
  domain/           Models, repository contract, day statistics, report formatting
  data/             JSON persistence, carry-over and migration
  platform/         Windows method-channel adapter
  presentation/     Today, Days, Preferences, popups and widgets
windows/runner/     Native tray, window, title bar theme, startup, single instance
test/               Persistence, interaction, layout, journey, failure-path tests
integration_test/   End-to-end journeys on the Windows embedder
docs/specs/         Feature contracts, module specs, source map, edge cases
scripts/            Context, verification, E2E, coverage, packaging, icon, demo video
~~~

## Package a portable release

Build first. Set FLUTTER_ROOT to your SDK directory and provide the **x64 release CRT directory** from your Visual Studio installation:

~~~powershell
.\scripts\package-windows.ps1 -FlutterSdk $env:FLUTTER_ROOT -RuntimeDirectory "C:\path\to\Microsoft.VCxxx.CRT" -ReleaseDirectory ".\build\windows\x64\runner\Release" -OutputDirectory ".\dist\release-build"
~~~

Choose a fresh output directory. The script includes runtime DLLs, Flutter assets, third-party notices, and a SHA-256 manifest, then creates a ZIP. Do not distribute only the EXE. See [Flutter's distribution guide](https://docs.flutter.dev/platform-integration/windows/building) and [third-party notices](packaging/THIRD-PARTY-NOTICES.txt).

Build outputs, ZIPs, local work files, IDE settings, and personal data are excluded from source control. Publish binaries as GitHub Release assets.

## Contributing

Bug reports, documentation improvements, and focused pull requests are welcome. See [CONTRIBUTING.md](CONTRIBUTING.md).

Use sample data in issues and screenshots. Do not upload activity JSON, credentials, or confidential work details.

## Current scope and limitations

- Windows x64 only; no web, mobile, macOS, or Linux app.
- No cloud sync, accounts, team dashboard, or automatic time accounting.
- Signing, clean-PC testing, sign-in startup, wake from sleep, and multi-monitor/DPI behavior require manual release checks.
- Closing the dashboard does not quit the app; this is intentional.

## License

FocusTrack source code is available under the [MIT License](LICENSE). Third-party components retain their respective licenses; see [third-party notices](packaging/THIRD-PARTY-NOTICES.txt).
