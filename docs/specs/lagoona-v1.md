# Lagoona: Sudoku — v1 spec

Status: ready-for-agent
Design canvas: https://claude.ai/artifact/RyJzxAmXdaZc6fQ551fhsA (every screen, the motion boards and the design system; the game artboards are playable prototypes)

## December 2026 updates

These refinements supersede the earlier screen descriptions and interaction rules where they differ.

- The skippable introduction includes a playable row and pencil marks. Home highlights Start Easy for a new player. The archive is always available from Daily, with no missed-day count on Home.
- Quiet mode overrides the timer, immediate checks and mistake limit. It preserves the usual preferences. With checks delayed, all player digits stay editable, counts and progress reflect filled cells, notes follow every entry and completion cues wait until the board is full. The timer still records elapsed play.
- Daily identity uses the Gregorian date in the device’s time zone. The daily share action offers a spoiler-free card or a date link. Recipients resume their own game. Replays never earn a new-best badge.
- Keep Start visible while the new-game options scroll. Allow the Home controls to stack at larger text sizes.
- A completed game and its record must recover together after interruption. Keep the legacy daily file until all destinations and the started-day index have been verified.

## Problem Statement

Most Sudoku apps on iPhone feel like spreadsheets with ads: dense grids, harsh colours, interruptions, streak guilt and pay-walled hints. People who play Sudoku to unwind want something that is calm to look at, satisfying to touch, honest about difficulty and that never nags them. They also want a single fresh puzzle each day they can share with others, without accounts, logins or a network connection.

## Solution

Lagoona is a native iPhone and iPad Sudoku app built around a single idea: the board is the hero, and everything else floats on Liquid Glass above it. It ships five difficulty levels (Easy, Medium, Hard, Expert, Master), generated on the device with guaranteed unique solutions, plus a daily challenge that is the same for everyone on a given date and works fully offline. Every interaction — selecting, placing, mistakes, finishing a row, solving — has a designed animation and haptic. It is free, has no ads, no accounts, no streaks and no network use.

## User Stories

### Starting and home

1. As a new player, I want a short, skippable three-card introduction on first launch, so that I learn the rules, notes and mistakes/hints before playing.
2. As a returning player, I want the introduction to never show again after I finish or skip it, so that I go straight to Home.
3. As any player, I want to reopen "How to play" from Settings and from the in-game menu, so that I can refresh the rules at any time.
4. As a player with a game in progress, I want Home to show that board large, with its difficulty, elapsed time and progress, so that I can see where I left off.
5. As a player with a game in progress, I want one "Continue" button on Home, so that I resume in a single tap.
6. As a player with nothing in progress, I want Home to show today's daily challenge in the board slot with a Play button, so that there is always an obvious next game.
7. As a player with nothing in progress, I want a "Past dailies" shortcut on Home showing how many of this month's dailies I haven't played, so that I can catch up.
8. As a player, I want one-tap buttons for Easy, Medium, Hard and Expert on Home, so that starting a common game is instant.
9. As a player, I want a "+" button on Home that opens a New game sheet with all five difficulties (including Master), short descriptions and options, so that I can choose deliberately.
10. As a player, I want the New game sheet to let me toggle "Mistake limit" and "Show timer" before starting, so that the game matches my mood.
11. As a player with a game in progress, I want to be asked before a new regular game replaces it, so that I never lose progress by accident.
12. As a player, I want Home to show today's date and the app name "Lagoona", so that the app feels personal and current.

### Playing

13. As a player, I want to tap a cell to select it, so that I can enter a number there.
14. As a player, I want the selected cell's row, column and box to be softly highlighted, so that I can scan for conflicts.
15. As a player, I want every cell containing the same number as the selected cell to be highlighted, so that I can see where that number already sits.
16. As a player, I want to drag my finger across cells to move the selection, so that I can move quickly without lifting.
17. As a player, I want to tap a number key to place that number in the selected cell, so that I can fill the board.
18. As a player, I want each number key to show how many of that number are still to be placed, so that I know what's left.
19. As a player, I want a number key to dim and show a check mark once all nine are placed, so that I stop reaching for it.
20. As a player, I want given numbers and my own numbers to look clearly different, so that I know which ones I can change.
21. As a player, I want a Notes mode toggle, so that I can pencil candidates into a cell.
22. As a player, I want to long-press a number key to toggle that pencil mark without switching modes, so that note-taking is fast.
23. As a player, I want pencil marks to sit in fixed positions inside the cell (1 top-left through 9 bottom-right), so that I can read them at a glance.
24. As a player, I want pencil marks matching the selected number to be highlighted, so that I can spot candidates.
25. As a player, I want pencil marks to remove themselves from a row, column and box when I place that number correctly there, so that my notes stay tidy.
26. As a Hard, Expert or Master player, I want "Fill in all notes" in the game menu, so that I can skip the tedious candidate-writing step.
27. As an Easy or Medium player, I want "Fill in all notes" to appear disabled with a short explanation, so that I understand why it's not available.
28. As a player, I want "Fill in all notes" to not count as a hint, so that using it doesn't spoil my stats.
29. As a player, I want an Erase button and long-press-to-erase on a cell, so that I can clear my own number or notes.
30. As a player, I want unlimited Undo for the whole game, so that I can back out of any line of thinking.
31. As a player, I want Undo to reselect the cell it changed, so that I can see what it undid.
32. As a player, I want the board, numbers and keypad to fit the screen comfortably without scrolling on any supported iPhone, so that I can play one-handed.

### Mistakes, hints and losing

33. As a player, I want a wrong number to turn orange, be underlined and shake, with a warning haptic, so that I notice immediately.
34. As a player, I want to see how many mistakes I have made out of three, so that I know how much room I have.
35. As a player, I want the round to end after three mistakes when the mistake limit is on, so that the challenge has stakes.
36. As a player who hit three mistakes, I want one "Second chance" per game that lets me keep going, so that one bad moment doesn't erase a long game.
37. As a player who already used the second chance, I want only "Start over" to be offered, so that the limit stays meaningful.
38. As a player, I want Undo to never give a mistake back, so that the mistake limit can't be gamed.
39. As a player, I want to turn off "Show mistakes instantly", so that I can solve without being told when I'm wrong.
40. As a player with instant mistakes off, I want wrong cells to be revealed only once the board is full, so that I can then fix them.
41. As a player with instant mistakes off, I want the mistake limit to be switched off and greyed out, so that the settings never contradict each other.
42. As a player, I want three hints per game, so that I can get unstuck a few times.
43. As a player, I want a hint to fill the correct number into the selected cell (or the first unsolved cell if the selected one is already right or is a given), so that hints are predictable.
44. As a player, I want the hint button to show how many hints remain, so that I can ration them.
45. As a player, I want hint-assisted solves to still count as solved, so that I'm not punished for asking for help.

### Timer and pausing

46. As a player, I want a running timer during play, so that I can see how long I've taken.
47. As a player, I want to hide the timer, so that I can play without time pressure.
48. As a player with the timer hidden, I want time still recorded for my stats, so that my history stays complete.
49. As a player, I want the timer to pause whenever the app leaves the screen or a sheet covers the board, so that my time is fair.
50. As a player, I want a pause button that blurs the board, so that I can step away without the board being visible.
51. As a player, I want times over an hour to display as h:mm:ss, so that long Master games read correctly.

### Finishing

52. As a player, I want a pink wave to run across a row, column or box the moment I complete it, with a haptic, so that progress feels rewarding.
53. As a player, I want a celebration when I solve the puzzle (a diagonal wave across the board, a confetti burst and a success haptic), so that solving feels great.
54. As a player, I want a results screen showing my time, mistakes and hints used, and whether it was a new best for that difficulty, so that I can see how I did.
55. As a player, I want "Next puzzle" on the results screen to open the New game sheet, so that I can keep playing.
56. As a player, I want to share my result as text or an image without spoilers, so that I can compare with friends.

### Daily challenge

57. As a player, I want one daily puzzle per calendar day that is identical for every player, so that I can talk about it with others.
58. As a player, I want the daily to work offline, so that I can play anywhere.
59. As a player, I want the daily's difficulty to rotate by weekday (Mon–Tue Easy, Wed–Thu Medium, Fri–Sat Hard, Sun Expert), so that the week has a rhythm.
60. As a player, I want a Daily tab with a month calendar showing solved, started, not-played and future days, so that I can see my month at a glance.
61. As a player, I want to play any past daily back to the app's launch date, so that I can catch up on days I missed.
62. As a player, I want to move between months in the calendar, so that I can reach older dailies.
63. As a player, I want the daily to be saved separately from my regular game, so that playing one never overwrites the other.
64. As a player who lost a daily, I want to restart it freely and still get it marked solved when I finish, so that dailies stay fun rather than competitive.
65. As a player, I want a daily's puzzle to never change once it has been released, even after app updates, so that the calendar is trustworthy.
66. As a player, I want no streak counters anywhere, so that the app never makes me feel guilty for skipping a day.

### Stats

67. As a player, I want a Stats tab with a difficulty switcher (All, Easy, Medium, Hard, Expert), so that I can compare levels.
68. As a player, I want to see best time and average time per difficulty, so that I can track improvement.
69. As a player, I want hint-assisted solves excluded from best time but included in average and win rate, so that best times are honest.
70. As a player, I want solved count, win rate, flawless solves (no mistakes, no hints) and dailies solved, so that I have a full picture.
71. As a player, I want abandoned games (replaced by a new one) to count against win rate, so that the stat is truthful.
72. As a player, I want a chart of my last ten solve times with the best highlighted and the average marked, so that I can see trends.
73. As a player, I want dailies to count in their difficulty's stats as well as "Dailies solved", so that every game counts.
74. As a player, I want to include Master in stats once I've played it, so that the hardest level is tracked too.

### Settings and themes

75. As a player, I want to choose a theme (Lagoon, Ink, Paper, Grape, Night), so that the app suits my taste.
76. As a player, I want Lagoon, Ink, Paper and Grape to follow System, Light or Dark appearance, so that the app matches my phone.
77. As a player choosing Night, I want the appearance setting to be greyed out because Night is always dark, so that the settings make sense.
78. As a player, I want toggles for highlight matching numbers, highlight row/column/box, auto-remove notes, show mistakes instantly and the three-mistake limit, so that I can tune assistance.
79. As a player, I want the same gameplay toggles available from the in-game menu's "Game settings" sheet, so that I can change them mid-game.
80. As a player, I want a Haptics toggle, so that I can turn off vibration.
81. As a player, I want settings to apply to every game and persist across launches, so that I set them once.
82. As a player, I want "Restart puzzle" in the in-game menu with a confirmation, so that I can start the same puzzle over.

### iPad and keyboard

83. As an iPad player, I want the tab bar to become a sidebar, so that navigation fits the larger screen.
84. As an iPad player in landscape, I want the board on the left and the keypad dock on the right, so that the board can be as large as possible.
85. As an iPad player in portrait, I want a larger board stacked above the dock, so that portrait play is comfortable.
86. As a player with a hardware keyboard, I want 1–9 to place, arrow keys to move, N to toggle notes, ⌘Z to undo and Space to pause, so that I can play without touching the screen.

### Accessibility

87. As a VoiceOver user, I want each cell announced as "Row r, column c, value/empty, given/incorrect", so that I can play without sight.
88. As a VoiceOver user, I want a rotor that jumps by box, so that I can move around the board efficiently.
89. As a VoiceOver user, I want number keys to announce how many remain, so that I know what's left.
90. As a player with Reduce Motion on, I want springs replaced by short crossfades, waves replaced by a single flash and no confetti, so that the app is comfortable.
91. As a player with Reduce Transparency on, I want glass replaced by solid surfaces with a hairline border, so that everything stays legible.
92. As a player using large text, I want labels and lists to scale with Dynamic Type, so that I can read them.
93. As a colour-blind player, I want errors to be signalled by underline and shake as well as colour, so that I never rely on colour alone.

### Trust and privacy

94. As a player, I want the app to work fully offline with no account, so that nothing stands between me and a puzzle.
95. As a player, I want no ads, tracking or analytics, so that my play is private.
96. As a player, I want my game to autosave continuously, so that quitting or a crash never loses progress.
97. As a player, I want the in-progress game restored exactly (numbers, notes, mistakes, hints, time, undo history) after relaunch, so that I can trust the app.

## Implementation Decisions

### Product and platform

- Name: App Store name "Lagoona: Sudoku"; home-screen label and in-app title "Lagoona". The icon is the supplied artwork (a 3×3 grid with a pink centre cell on lagoon teal), added as a 1024 px app icon. A layered Liquid Glass version made in Icon Composer is a later improvement.
- Targets: iPhone and iPad, iOS 27 minimum. Mac and Vision Pro are disabled for v1 even though the project template includes them.
- SwiftUI throughout, using the system Liquid Glass APIs: the native TabView (floating glass tab bar on iPhone, sidebar on iPad), the glass and prominent-glass button styles, the glass-effect modifier with interactive variants for the keypad, and glass effect containers so nearby glass shares one sampling region. Glass morph IDs drive the "+ → New game sheet" and "dock → pause sheet" morphs, and matched geometry drives "Home board → Game board".
- Glass rules (from the design system board): glass only on the control layer (tab bar, nav buttons, number dock, sheets, menus). The board is always an opaque surface. Tint is used only for meaning: the selected number, Notes on, and the primary action.
- English only, with every user-facing string localizable.
- Free, offline, no accounts, no network, no analytics, no ads, no Game Center, no iCloud in v1. Storage is designed so iCloud sync can be added later.
- No sounds in v1 and no Sounds toggle.

### Modules

The app is organised into a small number of deep modules. Each one hides a lot behind a narrow interface.

1. **Game model** (the test seam, see Testing Decisions). An observable object that owns one game session. Views send it *intents* and read its *state* and *feedback events*. It hides the rules, validation, notes bookkeeping, undo history, hint selection, mistake and second-chance rules, timer accounting, win/lose detection and autosave.
   - Intents: select cell, move selection (direction), place number, toggle note, toggle notes mode, erase, undo, hint, fill all notes, pause, resume, second chance, restart, app-became-inactive, app-became-active, sheet-presented, sheet-dismissed, update game options.
   - State it exposes: the 81 cells (given, value, notes, is-wrong-and-visible), selection, notes mode, mistakes, mistake limit active, hints left, second chance used, remaining count per number, progress, elapsed time, timer visibility, status (playing / paused / won / lost), the difficulty, and whether the game is a daily (and its date).
   - Feedback events, one stream consumed by the view layer to drive animation and haptics: selection changed (with ripple distances), number placed, mistake, note toggled, notes auto-cleared (cells), unit completed (cells with stagger distances; two or more units at once is flagged), number used up, hint landed (cell), undo/erase (cell), solved, lost. The view layer maps each event to the animation and haptic in the motion spec. This keeps all timing and feedback logic testable without UI.
2. **Puzzle engine**. Pure, deterministic functions that hide all solving and generation logic.
   - Generate(difficulty, seed) → puzzle (givens + solution). Algorithm: fill a complete valid grid with randomized backtracking from a seeded random number generator, then remove clues in a seeded order. A removal is kept only if a solution-counting solver (which stops at 2) still finds exactly one solution. The candidate is then graded and rejected if its grade doesn't match the requested difficulty.
   - Grade(puzzle) → difficulty plus the hardest technique required, using a human-technique solver. Standard technique ladder: Easy uses naked singles only (~38–45 clues). Medium adds hidden singles (~32–37). Hard adds naked/hidden pairs and triples plus pointing/claiming (~28–31). Expert adds X-Wing, Swordfish and XY-Wing (~24–27). Master adds chains and other advanced techniques (~22–25). Clue ranges are guidance; the technique decides. The ladder will be tuned after playtesting.
   - Candidates(board) → per-cell candidates, used by "Fill in all notes".
   - The engine's random source is its own seeded generator, never the system RNG, so the same seed yields the same puzzle on every device and OS version.
3. **Puzzle supply**. Hides the fact that Expert and Master generation can take seconds. It keeps a small ready queue per difficulty, refilled on a background task and persisted, so "New game" is always instant. If the queue is empty it shows a brief generating state rather than blocking the UI.
4. **Daily challenges**. Maps a calendar date to a puzzle: weekday decides the difficulty, the date decides the seed, and a pinned daily-generator version produces it. The first time a date's daily is opened, its puzzle is stored permanently so later engine changes can never alter a released daily. It also exposes the per-day status (solved / started / not played / future) for the calendar and the "unplayed this month" count. The earliest daily is the app's launch date.
5. **Persistence**. A storage interface with a production implementation (local, Codable files or SwiftData, chosen at build time) and an in-memory test implementation. It stores: the current regular game, the current daily game(s), finished-game records (for stats), released daily puzzles, settings, intro-seen flag and the puzzle supply queues. Writes happen after every intent that changes state (debounced), plus on app going inactive.
6. **Stats**. Pure aggregation over finished-game records: solved, lost and abandoned counts, win rate, best time (excluding hint-assisted), average time, flawless count, dailies solved and the last-10 series, per difficulty and "All".
7. **Clock**. An injectable time source used by the game model for elapsed-time accounting and by Daily for "today". The production clock is the system clock and the calendar uses the device's local time zone; the test clock is manually advanced.
8. **Settings**. Typed, persisted preferences: theme, appearance, five gameplay toggles, haptics, show timer and mistake limit defaults (the New game sheet's toggles write these). The game model receives the gameplay options and re-derives its state when they change mid-game.
9. **Theme**. Five palettes as design tokens (ground, surface, ink, ink-2, user digit, box line, cell line, peer, same-number, selected, ring, error, error background, accent, on-accent, highlighted note). Lagoon, Ink, Paper and Grape each have light and dark variants; Night is dark only. Exact values live in the design canvas (design system board and the Game artboard palettes). Pink text on light backgrounds uses the deeper pink for contrast. Error orange is deliberately distinct from accent pink in lightness.

### Gameplay rules (decided)

- One regular game plus one daily may be in progress at once. Starting a regular game while one is in progress asks to confirm, and the replaced game is recorded as abandoned.
- Mistakes are judged against the unique solution, not just immediate conflicts.
- With instant mistakes on (the default), a wrong number counts a mistake immediately. With the limit on (the default), the third mistake loses the game. Second chance resets mistakes to two and can be used once per game. After that, only Start over.
- With instant mistakes off, wrong numbers look normal and don't count. When the board is full, wrong cells are revealed and the player keeps fixing. The mistake limit is forced off and greyed out.
- Undo history is unlimited and persisted with the game. Undo restores numbers and notes, never mistakes or hints.
- A cell holding a correct number is locked: it can't be erased or overwritten.
- Hints: three per game. A hint fills the selected cell if it's empty or wrong, otherwise the first unsolved cell in reading order. Using a hint marks the game hint-assisted.
- "Fill in all notes" is available on Hard, Expert and Master. It replaces all notes with computed candidates, is undoable and isn't a hint.
- Auto-remove notes (default on): placing a correct number removes that number's notes from its row, column and box.
- Timer: counts only while the game is visible and no sheet covers the board. "Show timer" off hides it but still records time. It displays m:ss under an hour and h:mm:ss after.
- Restart (from the menu, confirmed) resets the same puzzle: numbers, notes, mistakes, hints, second chance, timer and undo history.
- Dailies: restart freely. A daily is marked solved the first time it's completed, whatever restarts happened.
- Stats: win rate is solved ÷ (solved + lost + abandoned). Best time excludes hint-assisted solves. Flawless means solved with 0 mistakes and 0 hints. Dailies count in their difficulty and in "Dailies solved".

### Screens (all in the design canvas)

- Home, in two states: game in progress (board preview with a glass Continue bar), and nothing in progress (today's daily board with a glass Play bar, plus a "Past dailies" row). Both have a "+" glass button, four quick-play buttons and the tab bar.
- First-launch intro: three cards (rules, notes, mistakes and hints), Skip and Next, ending in "Let's play".
- New game sheet: partial-height glass sheet morphing from "+", with five difficulty rows (description and pips), Mistake limit and Show timer toggles, and a Start button.
- Game: glass back button, title (difficulty and puzzle number), a glass capsule with pause and ••• buttons, a stats row (mistakes, progress, time), the board and the glass dock (Undo, Erase, Notes, Hint, keys 1–9 with remaining counts). Overlays: the pause sheet (dock morphs taller), the lost sheet, the solved sheet.
- ••• menu: a glass popover growing from the button with Restart puzzle, Fill in all notes (disabled below Hard, with a subtitle), How to play and Game settings.
- Game settings sheet: the five gameplay toggles plus Done. "Three-mistake limit" is greyed out when instant mistakes are off.
- Solved/results: headline, the finished board, time with the change against best, mistakes and hints, a new-best badge, Next puzzle, Share and Home.
- Daily tab: month calendar (solved, started, not played, today, future) with previous/next month glass buttons and a "Today" card.
- Stats tab: glass segmented control, best/average card, four tiles and the last-10 chart.
- Settings tab: theme cards, appearance segmented control, gameplay toggles, haptics and How to play.

### Motion, haptics and accessibility (decided; full spec on the two motion boards)

- Select: fill eases in over 180 ms; peers ripple outward 28–40 ms per step; selection haptic.
- Place: the key bulges to 1.12× (interactive glass); the number springs from 0.55 to 1 (response 0.32, damping 0.62); light impact.
- Mistake: three shakes in 360 ms, orange plus underline, a mistake pip pops; warning notification haptic.
- Note: fade-scale in over 180 ms; soft impact. Auto-cleared notes shrink away 70 ms apart.
- Unit complete: a pink wave lifts cells 3–4 pt with a 40 ms stagger outward from the placed cell; medium impact (rigid for two or more units).
- Number used up: the count flips to ✓ and the key dims to 35%.
- Hint: the cell pulses twice, the number drops in and the badge flips; light impact.
- Undo/erase: the number shrinks out in 260 ms ease-in and the undo arrow kicks back; soft impact.
- Pause: the board blurs over 320 ms and the dock morphs into the pause sheet.
- Solve: a diagonal wave from the final cell (35 ms stagger), confetti and a success haptic; the results sheet rises at about 1 s and the time counts up.
- Transitions: Home board → Game board (matched geometry, Continue bar → dock, 640 ms); "+" → New game sheet (glass morph; Home recedes to 93% and dims; swipe down reverses); dock → pause; final number → results.
- Gestures: tap, drag-select, tap a key, long-press a key (note), long-press a cell (erase), swipe a sheet down, edge-swipe back (autosaves), and hardware keyboard shortcuts.
- Reduce Motion, Reduce Transparency, VoiceOver, Dynamic Type and the Haptics toggle behave as described in the user stories.

## Testing Decisions

- **What makes a good test here:** it drives the app the way a player does, by sending intents to the game model (and to Daily, Stats and Settings through the same app-level model), then asserts only on observable state and emitted feedback events. Tests never reach into internals such as the undo stack layout, solver data structures or storage formats. A test should still pass after any refactor that keeps behaviour the same.
- **One seam:** the game model, created through a single app-level factory that takes an injectable clock, an injectable store (in-memory for tests) and an injectable seed source. Everything is tested through it:
  - Rules: placing, notes, auto-remove, erase locking, unlimited undo that never refunds mistakes, hint targeting, fill-all-notes gating by difficulty, mistake counting, limit and second chance, instant-mistakes-off reveal at full board, restart.
  - Feedback events: the right event, cells and stagger distances for selection ripples, unit completion (including multi-unit), number used up, hint, mistake and solve. These encode the motion spec without any UI.
  - Timer: advancing the fake clock while playing, paused, inactive, sheet presented and hidden-timer; h:mm:ss boundaries.
  - Persistence: autosave and restore round-trip (numbers, notes, mistakes, hints, time, undo history) using the in-memory store; abandonment recorded when a game is replaced.
  - Daily: a fixed date yields a fixed puzzle (a golden test that freezes a handful of dates against known puzzles); weekday difficulty rotation; a stored daily is reused even if the generator changes; past-day availability back to launch date; status per day.
  - Stats: aggregates computed after scripted sequences of games, including hint-assisted exclusion from best time and abandoned games in win rate.
- **Generator property test** (through the same seam, by starting many new games with seeds): for thousands of seeds per difficulty, every puzzle has exactly one solution, its givens agree with that solution, and its grade matches the requested difficulty. Expert and Master runs may be tagged as slow.
- **UI:** a small set of UI smoke tests (launch → intro → Home → start Easy → place a number → pause/resume) to catch wiring breaks. Animation timing is verified through feedback events, not pixels.
- **Framework:** Swift Testing for unit and property tests, XCUITest for the smoke tests.
- **Prior art:** none. The repo currently contains only the Xcode template. These tests set the pattern.

## Out of Scope

- iCloud sync, Game Center, leaderboards, friends and any online features.
- Accounts, ads, in-app purchases and analytics.
- Hints that explain techniques (step-by-step solving guidance).
- A manual "Check" button.
- Sounds and music.
- Streaks, badges, achievements and trophies.
- Mac and Vision Pro builds.
- Widgets, Live Activities and App Clips.
- Languages other than English.
- Puzzle variants (Killer, Diagonal, 6×6 and so on), importing puzzles and printing.
- A layered Icon Composer icon (v1 uses the supplied flat artwork).

## Further Notes

- The earlier explorations on the canvas (Ink & Tangerine, other palettes, calculator keypad, tinted glass) are reference only. Ink, Paper, Grape and Night ship as themes; the calculator keypad layout doesn't.
- The prototype puzzle shown on every artboard is a sample, not a daily.
- Generation time for Expert and Master should be measured early on a real device. If the ready queue can't keep up, the fallback is a bundled seed list for those levels, still verified by the same property test.
- If the daily-generator version ever has to change, it must only apply to dates after the change ships.
