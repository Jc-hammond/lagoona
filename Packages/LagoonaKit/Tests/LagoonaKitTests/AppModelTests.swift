import Foundation
import Testing
@testable import LagoonaKit

let utc: Calendar = {
    var c = Calendar(identifier: .gregorian)
    c.timeZone = TimeZone(identifier: "UTC")!
    return c
}()

/// Noon UTC on the given day.
func noon(_ year: Int, _ month: Int, _ day: Int) -> Date {
    DayKey(year: year, month: month, day: day).date.addingTimeInterval(12 * 3600)
}

@MainActor
func makeApp(store: Store = MemoryStore(), clock: TestClock = TestClock(noon(2026, 10, 18)), delay: Duration = .zero) -> AppModel {
    AppModel(store: store, clock: clock, calendar: utc, seed: { 7 }, saveDelay: delay)
}

@MainActor
func solveAll(_ game: GameModel) {
    for i in 0..<81 where game.cell(i).value != game.puzzle.solution[i] {
        game.select(i)
        game.erase()
        game.place(game.puzzle.solution[i])
    }
}

@MainActor
func firstEmpty(_ game: GameModel) -> Int { (0..<81).first { game.cell($0).value == 0 }! }

@MainActor
@Suite("App: saving and restoring")
struct PersistenceTests {
    @Test func gameRestoresExactly() throws {
        let store = MemoryStore()
        let clock = TestClock(noon(2026, 10, 18))
        let app = makeApp(store: store, clock: clock)
        let game = app.startGame(.easy)
        game.setOnScreen(true)
        let a = firstEmpty(game)
        game.select(a); game.place(game.puzzle.solution[a] % 9 + 1)
        let b = (0..<81).first { game.cell($0).value == 0 && $0 != a }!
        game.select(b); game.toggleNote(3); game.toggleNote(5)
        game.hint()
        clock.advance(42)
        app.setAppActive(false)

        let restored = try #require(makeApp(store: store, clock: clock).regularGame)
        #expect(restored.state == game.state)
        #expect(restored.elapsed == 42)
        restored.undo()
        #expect(restored.cell(restored.selected).value == 0)
    }

    @Test func savesAreDebouncedUntilFlush() {
        let store = MemoryStore()
        let app = makeApp(store: store, delay: .seconds(60))
        let game = app.startGame(.easy)
        game.select(firstEmpty(game)); game.toggleNote(1)
        let before = store.load(GameState.self, for: .regularGame)
        #expect(before?.notes != game.state.notes)
        app.flush()
        #expect(store.load(GameState.self, for: .regularGame)?.notes == game.state.notes)
    }

    @Test func replacedGameCannotOverwriteTheSave() {
        let store = MemoryStore()
        let app = makeApp(store: store)
        let old = app.startGame(.easy)
        let new = app.startGame(.medium)
        old.setOnScreen(false) // late callback from the old screen
        #expect(store.load(GameState.self, for: .regularGame)?.id == new.state.id)
    }

    @Test func settingsPersistAndApply() {
        let store = MemoryStore()
        let app = makeApp(store: store)
        let game = app.startGame(.easy)
        app.updateSettings { $0.options.highlightPeers = false; $0.theme = .night }
        #expect(!game.options.highlightPeers)
        let reopened = makeApp(store: store)
        #expect(reopened.settings.theme == .night)
        #expect(reopened.settings.effectiveAppearance == .dark)
        #expect(reopened.regularGame?.options.highlightPeers == false)
    }
}

@MainActor
@Suite("App: regular games and records")
struct RegularGameTests {
    @Test func startingWhenReadyGeneratesOffTheMainThread() async {
        let app = makeApp()
        #expect(!app.isReady(.master))
        let game = await app.startGameWhenReady(.master)
        #expect(game.difficulty == .master)
        #expect(app.regularGame === game)
    }

    @Test func replacingUnfinishedGameRecordsAbandoned() {
        let app = makeApp()
        #expect(!app.hasGameInProgress)
        app.startGame(.easy)
        #expect(app.hasGameInProgress)
        app.startGame(.medium)
        #expect(app.records.map(\.outcome) == [.abandoned])
        #expect(app.records.first?.difficulty == .easy)
    }

    @Test func solvingRecordsAndReportsResult() throws {
        let clock = TestClock(noon(2026, 10, 18))
        let app = makeApp(clock: clock)
        let game = app.startGame(.easy)
        clock.advance(50) // Home: the clock doesn't run off screen
        game.setOnScreen(true)
        clock.advance(100)
        solveAll(game)
        #expect(game.status == .won)
        #expect(!app.hasGameInProgress)
        let result = try #require(app.lastResult)
        #expect(result.elapsed == 100)
        #expect(result.isNewBest)
        #expect(app.records.map(\.outcome) == [.solved])
        app.startGame(.easy) // finished games aren't abandoned
        #expect(app.records.count == 1)
    }

    @Test func hintAssistedSolveIsNotABest() throws {
        let app = makeApp()
        let game = app.startGame(.easy)
        game.select(firstEmpty(game)); game.hint()
        solveAll(game)
        #expect(app.lastResult?.isNewBest == false)
        #expect(app.stats(for: .easy).best == nil)
        #expect(app.stats(for: .easy).solved == 1)
    }

    @Test func leavingALostGameRecordsLoss() {
        let app = makeApp()
        let game = app.startGame(.easy)
        let i = firstEmpty(game)
        game.select(i)
        for _ in 0..<3 { game.place(game.puzzle.solution[i] % 9 + 1); game.erase() }
        #expect(game.status == .lost)
        #expect(app.hasGameInProgress)
        game.restart()
        #expect(app.records.map(\.outcome) == [.lost])
        game.restart() // restarting a game in progress records nothing
        #expect(app.records.count == 1)
    }
}

@MainActor
@Suite("App: dailies")
struct DailyTests {
    @Test func difficultyRotatesByWeekday() {
        #expect(DailyChallenges.difficulty(for: DayKey(year: 2026, month: 10, day: 19)) == .easy) // Monday
        #expect(DailyChallenges.difficulty(for: DayKey(year: 2026, month: 10, day: 20)) == .easy)
        #expect(DailyChallenges.difficulty(for: DayKey(year: 2026, month: 10, day: 21)) == .medium)
        #expect(DailyChallenges.difficulty(for: DayKey(year: 2026, month: 10, day: 22)) == .medium)
        #expect(DailyChallenges.difficulty(for: DayKey(year: 2026, month: 10, day: 23)) == .hard)
        #expect(DailyChallenges.difficulty(for: DayKey(year: 2026, month: 10, day: 24)) == .hard)
        #expect(DailyChallenges.difficulty(for: DayKey(year: 2026, month: 10, day: 18)) == .expert) // Sunday
    }

    /// Frozen: if this fails, released dailies would change for players. Never update casually.
    @Test func dailyPuzzlesAreFrozen() {
        // A complete week exercises every weekday and daily difficulty.
        let week = [
            goldenDaily20261001,
            "000201500000000609802009047004007001000020000700100400610400902409000000008903000",
            "008004000900086003000000580300090700580703049009020006073000000800630004000100900",
            "000690000060000340007300600605000900302509807001000403008006200053000080000052000",
            "218095000796040080040670010029100006000080000800006190080062030030050928000810467",
            "070900000509700423208030000785006140100090006096100782000010308821003905000008010",
            "006020745008000063000706000025630000004209500000014320000803000560000900841050600",
        ]
        for (offset, expected) in week.enumerated() {
            let date = DayKey(year: 2026, month: 10, day: 1).adding(days: offset)
            #expect(DailyChallenges.generate(for: date).givens.string == expected, "Changed puzzle for \(date)")
        }
    }

    @Test func releasedDailyIsReusedEvenIfGenerationChanges() {
        let store = MemoryStore()
        store.save(["2026-10-05": samplePuzzleMedium], for: .releasedDailies)
        let app = makeApp(store: store)
        #expect(app.dailyPuzzle(for: DayKey(year: 2026, month: 10, day: 5)) == samplePuzzleMedium)
    }

    @Test func availabilityAndStatuses() throws {
        // An install from before the install day was recorded: every day since the first counts.
        let store = MemoryStore()
        store.save(AppSettings(), for: .settings)
        let app = makeApp(store: store)
        #expect(app.settings.installDay == DailyChallenges.firstDay)
        let today = DayKey(year: 2026, month: 10, day: 18)
        #expect(app.today == today)
        #expect(app.openDaily(DayKey(year: 2026, month: 9, day: 30)) == nil)
        #expect(app.openDaily(today.adding(days: 1)) == nil)
        #expect(app.dailyStatus(today) == .today)
        #expect(app.dailyStatus(today.adding(days: -1)) == .notPlayed)
        #expect(app.dailyStatus(today.adding(days: 1)) == .future)
        #expect(app.unplayedDailies(inMonthOf: today) == 18)

        let past = DayKey(year: 2026, month: 10, day: 2)
        let game = try #require(app.openDaily(past))
        game.select(firstEmpty(game)); game.toggleNote(4)
        #expect(app.dailyStatus(past) == .started)
        solveAll(game)
        #expect(app.dailyStatus(past) == .solved)
        #expect(app.unplayedDailies(inMonthOf: today) == 17)
        #expect(app.stats(for: nil).dailiesSolved == 1)
    }

    @Test func unplayedCountStartsAtInstallDay() throws {
        let store = MemoryStore()
        let clock = TestClock(noon(2026, 10, 18))
        var app = makeApp(store: store, clock: clock)
        let oct18 = DayKey(year: 2026, month: 10, day: 18)
        #expect(app.settings.installDay == oct18)
        #expect(app.unplayedDailies(inMonthOf: oct18) == 1) // only today, not the 17 days before

        // Earlier dailies are still there to play; solving one changes nothing owed.
        let past = DayKey(year: 2026, month: 10, day: 2)
        #expect(app.dailyStatus(past) == .notPlayed)
        solveAll(try #require(app.openDaily(past)))
        #expect(app.dailyStatus(past) == .solved)
        #expect(app.unplayedDailies(inMonthOf: oct18) == 1)

        // Two days on, after a relaunch: the install day is remembered, missed days add up.
        app.setAppActive(false)
        clock.advance(2 * 24 * 3600)
        app = makeApp(store: store, clock: clock)
        #expect(app.settings.installDay == oct18)
        #expect(app.unplayedDailies(inMonthOf: app.today) == 3)
        solveAll(try #require(app.openDaily(oct18.adding(days: 1))))
        #expect(app.unplayedDailies(inMonthOf: app.today) == 2)

        // A later month counts from its first day.
        clock.advance(14 * 24 * 3600) // 3 November
        app.refreshDay()
        #expect(app.unplayedDailies(inMonthOf: app.today) == 3)
    }

    @Test func installBeforeTheFirstDailyCountsFromTheFirstDaily() {
        let app = makeApp(clock: TestClock(noon(2026, 9, 20)))
        #expect(app.firstCountedDaily == DailyChallenges.firstDay)
    }

    @Test func dailySavesSeparatelyAndRestartsFreely() throws {
        let store = MemoryStore()
        let app = makeApp(store: store)
        let regular = app.startGame(.easy)
        let daily = try #require(app.openDaily(app.today))
        let i = firstEmpty(daily)
        daily.select(i)
        for _ in 0..<3 { daily.place(daily.puzzle.solution[i] % 9 + 1); daily.erase() }
        #expect(daily.status == .lost)
        daily.restart()
        #expect(app.records.isEmpty)
        #expect(app.regularGame === regular)

        daily.select(i); daily.toggleNote(2)
        let reopened = makeApp(store: store)
        let resumed = try #require(reopened.openDaily(reopened.today))
        #expect(resumed.cell(i).notes == [2])
        #expect(reopened.regularGame?.state == regular.state)
    }

    @Test func solvingADailyTwiceCountsOnce() throws {
        let app = makeApp()
        let daily = try #require(app.openDaily(app.today))
        solveAll(daily)
        daily.restart()
        solveAll(daily)
        #expect(app.records.count == 1)
        #expect(app.lastResult?.puzzle.givens == daily.puzzle.givens) // results still shown for the replay
    }

    @Test func crossingMidnightUpdatesToday() {
        final class Flag: @unchecked Sendable { var fired = false }
        let clock = TestClock(noon(2026, 10, 18))
        let app = makeApp(clock: clock)
        let oct18 = DayKey(year: 2026, month: 10, day: 18)
        #expect(app.dailyStatus(oct18) == .today)
        #expect(app.unplayedDailies(inMonthOf: oct18) == 1)

        let sameDay = Flag()
        withObservationTracking { _ = app.today } onChange: { sameDay.fired = true }
        clock.advance(6 * 3600)
        app.setAppActive(true)
        #expect(!sameDay.fired) // nothing re-renders while it's still the same day

        let nextDay = Flag()
        withObservationTracking { _ = app.today } onChange: { nextDay.fired = true }
        clock.advance(6 * 3600 + 30) // 00:00:30 on the 19th
        app.setAppActive(true) // what the app does when it becomes active
        #expect(nextDay.fired)
        #expect(app.today == oct18.adding(days: 1))
        #expect(app.dailyStatus(oct18) == .notPlayed)
        #expect(app.dailyStatus(oct18.adding(days: 1)) == .today)
        #expect(app.unplayedDailies(inMonthOf: app.today) == 2)

        let timeChange = Flag()
        withObservationTracking { _ = app.today } onChange: { timeChange.fired = true }
        clock.advance(24 * 3600)
        app.refreshDay() // what the app does on a day or significant time change
        #expect(timeChange.fired)
        #expect(app.today == oct18.adding(days: 2))
    }

    @Test func dailySolveIsTheFirstSolve() throws {
        let clock = TestClock(noon(2026, 10, 18))
        let app = makeApp(clock: clock)
        #expect(app.dailySolve(app.today) == nil)
        let daily = try #require(app.openDaily(app.today))
        daily.setOnScreen(true)
        let i = firstEmpty(daily)
        daily.select(i); daily.place(daily.puzzle.solution[i] % 9 + 1); daily.erase()
        daily.select(i); daily.hint()
        clock.advance(200)
        solveAll(daily)
        let solve = try #require(app.dailySolve(app.today))
        #expect(solve.elapsed == 200)
        #expect(solve.mistakes == 1)
        #expect(solve.hintsUsed == 1)
        #expect(app.dailySolve(app.today.adding(days: -1)) == nil)

        daily.restart() // a replay doesn't replace the solve that counts
        clock.advance(50)
        solveAll(daily)
        #expect(app.dailySolve(app.today) == solve)
    }
}

@Suite("Stats")
struct StatsTests {
    func record(_ difficulty: Difficulty, _ outcome: GameRecord.Outcome, _ time: TimeInterval,
                mistakes: Int = 0, hints: Int = 0, daily: DayKey? = nil, at offset: TimeInterval) -> GameRecord {
        GameRecord(id: UUID(), difficulty: difficulty, daily: daily, outcome: outcome, elapsed: time,
                   mistakes: mistakes, hintsUsed: hints, finishedAt: Date(timeIntervalSince1970: offset))
    }

    @Test func aggregates() {
        let records = [
            record(.easy, .solved, 200, at: 1),
            record(.easy, .solved, 150, hints: 1, at: 2),
            record(.easy, .solved, 180, mistakes: 1, at: 3),
            record(.easy, .lost, 90, at: 4),
            record(.easy, .abandoned, 30, at: 5),
            record(.medium, .solved, 400, daily: DayKey(year: 2026, month: 10, day: 3), at: 6),
        ]
        let easy = Stats.compute(records, difficulty: .easy)
        #expect(easy.solved == 3)
        #expect(easy.winRate == 0.6)
        #expect(easy.best == 180)
        #expect(easy.average == 530.0 / 3)
        #expect(easy.flawless == 1)
        #expect(easy.recentTimes == [200, 150, 180])

        let all = Stats.compute(records, difficulty: nil)
        #expect(all.dailiesSolved == 1)
        #expect(all.solved == 4)
        #expect(Stats.compute([], difficulty: nil).winRate == nil)
    }

    @Test func recentKeepsLastTen() {
        let records = (0..<15).map { record(.hard, .solved, TimeInterval($0), at: TimeInterval($0)) }
        #expect(Stats.compute(records, difficulty: .hard).recentTimes == (5..<15).map(TimeInterval.init))
    }
}

let goldenDaily20261001 = "200079650076030002000012000002000305650000017809000200000380000100020580028140006"
