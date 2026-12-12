# Lagoona

Lagoona is a calm, native Sudoku game for iPhone and iPad, built in SwiftUI with Liquid Glass. It has five difficulty levels (Easy, Medium, Hard, Expert and Master). Puzzles are generated on the device from a seeded generator, which keeps only puzzles with exactly one solution, and a human-technique grader decides their difficulty. Each calendar day has a daily challenge that is the same for every player and works offline. A month calendar lets you play any past daily. You also get notes, unlimited undo, three hints per game, an optional three-mistake limit with one second chance, and a Stats tab with best and average times, win rate, flawless solves and a chart of your last ten times. There are five themes (Lagoon, Ink, Paper, Grape and Night). Play is offline with no accounts or ads. Progress is saved on the device. In Settings, About Lagoona includes How to play and links that open support, feedback and the privacy policy in your browser.

New players can try a digit and a pencil mark, skip the lesson, or start Easy from Home. Each theme has its own illustrated coastline. The daily card makes way for Continue when you have a regular game in progress. Use More levels or the plus button for all five difficulty levels. Quiet mode hides the timer, disables the mistake limit and waits until the grid is full to check answers. Turning Quiet off restores the previous preferences.

From a daily result, choose **Share → Share challenge link** to send the date, score and a link such as `lagoona://daily/2026-10-01`. The recipient needs Lagoona installed. If a messaging app leaves the link as plain text, use the date in the Daily calendar. A future puzzle unlocks on the recipient’s local day. Sharing never includes moves or a solution. Only the first completion counts toward Stats.

<p align="center">
  <img width="250" src="docs/images/01-play.jpg" alt="Playing a Hard puzzle">
  <img width="250" src="docs/images/02-daily.jpg" alt="Daily challenge calendar">
  <img width="250" src="docs/images/04-themes.jpg" alt="Themes">
</p>

## Try the beta

Lagoona is in public beta on TestFlight: **https://testflight.apple.com/join/wfQ8kpjz**

## Tech stack

- **Swift and SwiftUI**, using the iOS 27 Liquid Glass APIs (`glassEffect`, the `.sidebarAdaptable` tab view, zoom navigation transitions). The app target uses the Swift 5 language mode with default `MainActor` isolation. The package uses `swift-tools-version: 6.2`.
- **Swift Charts** for the solve-time chart on the Stats tab.
- **Observation** (`@Observable`) for the app and game models.
- **Swift Testing** for unit tests and **XCTest/XCUITest** for UI smoke tests.
- **Minimum OS:** iOS 27.0, iPhone and iPad. Building it needs Xcode 27.
- **No third-party dependencies.** The only package is the local `LagoonaKit`.

## Architecture

The code has two layers. One is a UI-free local Swift package (`LagoonaKit`) that holds all game logic and state. The other is a thin SwiftUI app target (`Sudoku`) that renders the state and sends user actions.

**LagoonaKit** (`Packages/LagoonaKit/Sources/LagoonaKit/`)

| Area | Responsibility |
| --- | --- |
| `Engine/` | Pure, deterministic puzzle logic. `SeededGenerator` is the RNG, so a seed gives the same puzzle on every device. `PuzzleEngine` fills a grid and removes clues while `Solver` confirms the solution is still unique. `Grader` rates each puzzle by the hardest human technique it needs: singles, then pairs, triples and pointing/claiming, then X-Wing, Swordfish and XY-Wing, then beyond. |
| `Game/` | `GameModel` is an `@Observable` object that owns one game session. It handles placing digits, notes, erase, undo, hints, "fill in all notes", mistakes and second chance, pause and the timer. It sends `Feedback` events (placed, mistake, units completed, solved and others) that the views map to animations and haptics. `GameState` is the Codable snapshot of a game. `Clock` lets tests inject the time. |
| `App/` | `AppModel` is the single app-level object that views and tests both use. It owns the regular game, the open daily, finished-game records and settings. `DailyLibrary` manages the archive and previews. `SaveCoordinator` handles delayed writes, retries and completion recovery. `PuzzleSupply` keeps a small persisted queue of ready puzzles per difficulty and refills it off the main thread, so new games start instantly. |
| `Daily/` | `DailyChallenges` maps a date to a puzzle. The weekday sets the difficulty and a hash of the date sets the seed. |
| `Stats/` | Pure aggregation over finished-game records: solved, lost and abandoned counts, win rate, best time (excluding hinted solves), average time, flawless solves, dailies solved and recent times. |
| `Settings/` | `AppSettings` and `GameOptions` hold the theme, appearance, haptics and gameplay toggles. |
| `Storage/` | The `Store` protocol with `FileStore` (production) and `MemoryStore` (tests and UI testing). |

**App target** (`Sudoku/`) contains the SwiftUI screens: Home, Game (board, dock, confetti), Daily, Stats, Settings, Results and Intro. It also has the theme palettes, the haptics mapping and a `Router` for navigation. `MyApp.swift` creates one `AppModel` with a `FileStore`, or with a `MemoryStore` when the app is launched with `-uiTesting`. It forwards scene-phase and day-change notifications to the model.

**Data flow:** a view calls an intent on `GameModel` (for example `place(_:)` or `undo()`). The model updates its `GameState`, sends a `Feedback` event and notifies `AppModel`. `AppModel` schedules a debounced save, records finished games for stats and flushes pending saves when the app goes inactive. SwiftUI re-renders through Observation.

**Persistence:** each value is saved as a versioned JSON file in Application Support (`Lagoona/`). Writes are atomic and use file protection. Saved data includes the regular game, each daily game, the list of started dailies, the released daily puzzles, records, settings and the puzzle queues. A daily puzzle is stored the first time it is opened, so later engine changes can't alter it. A file that won't decode is kept aside. During migration, the legacy daily file stays in place until each new save and its index can be read back. A win writes its board and record history to a recovery file before updating either destination. The next launch replays a pending finish safely. If a write fails, the app offers Retry.

## Project layout

```
Sudoku.xcodeproj/          Xcode project (app target "Sudoku", UI test target "SudokuUITests")
Sudoku/                    SwiftUI app: App/, Home/, Game/, Daily/, Stats/, Settings/,
                           Results/, Intro/, Components/, Theme/, app icon, privacy manifest
SudokuUITests/             XCUITest smoke tests
Packages/LagoonaKit/       Local Swift package with all game logic
  Sources/LagoonaKit/      Engine/, Game/, App/, Daily/, Stats/, Settings/, Storage/
  Tests/LagoonaKitTests/   Swift Testing unit tests and saved-format JSON fixtures
docs/specs/lagoona-v1.md   Product and implementation spec for v1
docs/images/               README screenshots
```

## Build & run

Requirements: Xcode 27 and an iOS 27 simulator (or a device on iOS 27).

1. Open `Sudoku.xcodeproj` in Xcode.
2. Select the **Sudoku** scheme and an iPhone or iPad simulator.
3. Run (⌘R).

To build from the command line without code signing:

```sh
xcodebuild build \
  -project Sudoku.xcodeproj \
  -scheme Sudoku \
  -destination 'platform=iOS Simulator,name=iPhone 18 Pro' \
  CODE_SIGNING_ALLOWED=NO
```

Swap in the name of any iOS 27 simulator you have (`xcrun simctl list devices available`). To run on a device, set your own development team in the target's Signing settings.

## Tests

The unit tests are in the `LagoonaKit` package. They cover the game model, puzzle engine, dailies, stats and saved-data compatibility. Run them from the package directory:

```sh
cd Packages/LagoonaKit
xcodebuild test \
  -scheme LagoonaKit \
  -destination 'platform=iOS Simulator,name=iPhone 18 Pro' \
  CODE_SIGNING_ALLOWED=NO
```

The UI smoke tests (`SudokuUITests`) run from Xcode with the **Sudoku** scheme (⌘U).

The UI journeys cover disk-backed relaunch, daily links, Quiet mode at accessibility sizes and both result paths. They save screenshots as XCTest attachments. Use a dedicated simulator for UI tests.

The [Sudoku checks workflow](.github/workflows/sudoku.yml) always runs the unsigned Release build and package tests on pull requests and main pushes. App and runtime changes also exercise iPhone and iPad. Generation, engine test, project and workflow changes run the release benchmark. Documentation changes need only the baseline checks.

Before distributing a build, manually run Sudoku checks on the candidate revision or push a `v*` release tag. Both run the full suite. Confirm the run SHA matches `git rev-parse HEAD`, record the build result and nonzero test counts, and link the benchmark output and both device result bundles in the release handoff. Recheck after any commit.

To compare generation time on the same Mac, use a release build on macOS 27 or later.

```sh
LAGOONA_BENCHMARK=1 swift test --package-path Packages/LagoonaKit -c release --filter PerformanceTests
```

The benchmark reports the median and slowest of ten fixed seeds per difficulty. The standard tests freeze the first week of daily boards. Use `LAGOONA_SLOW_TESTS=1` for 1,000 generation samples per difficulty.

## License

The source is available for reference only. All rights reserved. See [LICENSE](LICENSE).
