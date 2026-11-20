import Foundation
import Testing
@testable import LagoonaKit

/// Counts what goes in and out of a MemoryStore.
final class CountingStore: Store, @unchecked Sendable {
    let base = MemoryStore()
    private(set) var bytesWritten: [StoreKey: Int] = [:]
    private(set) var reads: [StoreKey] = []

    func data(for key: StoreKey) -> Data? { reads.append(key); return base.data(for: key) }
    func setData(_ data: Data?, for key: StoreKey) {
        bytesWritten[key, default: 0] += data?.count ?? 0
        base.setData(data, for: key)
    }
    func reset() { bytesWritten = [:]; reads = [] }
}

let today18 = DayKey(year: 2026, month: 10, day: 18)

@MainActor
@Suite("App: daily saves")
struct DailyStorageTests {
    /// Bytes written by one move in today's daily after `solved` earlier dailies were solved.
    func bytesForOneMove(afterSolving solved: Int) throws -> [StoreKey: Int] {
        let store = CountingStore()
        // Quick-to-solve stand-ins for the released dailies, plus a real puzzle for today.
        var released = [today18.key: samplePuzzleMedium]
        for d in 1...solved { released[DayKey(year: 2026, month: 10, day: d).key] = nearlySolved([0, 40, 80]) }
        store.save(released, for: .releasedDailies)
        let app = makeApp(store: store)
        for d in 1...solved { solveAll(try #require(app.openDaily(DayKey(year: 2026, month: 10, day: d)))) }
        #expect(app.stats(for: nil).dailiesSolved == solved)

        let game = try #require(app.openDaily(today18))
        game.select(firstEmpty(game)); game.toggleNote(4) // starts it
        store.reset()
        let i = firstEmpty(game)
        game.select(i)
        game.place(game.puzzle.solution[i])
        return store.bytesWritten
    }

    @Test func oneMoveWritesOnlyThatDay() throws {
        let few = try bytesForOneMove(afterSolving: 1)
        let many = try bytesForOneMove(afterSolving: 15)
        #expect(Set(many.keys) == [.dailyGame(today18.key)])
        #expect(few == many)
    }

    @Test func wonGameDropsItsUndoHistory() throws {
        let store = MemoryStore()
        let app = makeApp(store: store)
        let game = try #require(app.openDaily(today18))
        solveAll(game)
        #expect(game.state.history.isEmpty)
        #expect(store.load(GameState.self, for: .dailyGame(today18.key))?.history.isEmpty == true)
    }

    @Test func inProgressDailyRestoresExactly() throws {
        let store = MemoryStore()
        let app = makeApp(store: store)
        let game = try #require(app.openDaily(today18))
        let a = firstEmpty(game)
        game.select(a); game.place(game.puzzle.solution[a] % 9 + 1); game.erase()
        game.toggleNote(2); game.toggleNote(6)
        let b = (0..<81).first { game.cell($0).value == 0 && $0 != a }!
        game.select(b); game.place(game.puzzle.solution[b])
        app.setAppActive(false)

        let reopened = makeApp(store: store)
        #expect(reopened.dailyStatus(today18) == .started)
        let restored = try #require(reopened.openDaily(today18))
        #expect(restored.state == game.state)
        #expect(restored.state.history.count == 5)
        restored.undo()
        #expect(restored.cell(b).value == 0)
        restored.undo()
        #expect(restored.cell(a).notes == [2])
    }

    @Test func reopeningADayPicksUpItsUnsavedMoves() throws {
        let store = MemoryStore()
        let app = makeApp(store: store, delay: .seconds(60))
        let game = try #require(app.openDaily(today18))
        game.select(firstEmpty(game)); game.toggleNote(3)
        try #require(app.openDaily(today18.adding(days: -1)))
        let again = try #require(app.openDaily(today18))
        #expect(again.state == game.state)
    }

    @Test func launchReadsNoDailyGames() throws {
        let store = CountingStore()
        let app = makeApp(store: store)
        for d in [2, 3] {
            let game = try #require(app.openDaily(DayKey(year: 2026, month: 10, day: d)))
            game.select(firstEmpty(game)); game.toggleNote(1)
        }
        store.reset()
        let relaunched = makeApp(store: store)
        #expect(!store.reads.contains { if case .dailyGame = $0 { true } else { false } })
        #expect(relaunched.dailyStatus(DayKey(year: 2026, month: 10, day: 2)) == .started)
        #expect(relaunched.dailyStatus(DayKey(year: 2026, month: 10, day: 4)) == .notPlayed)
    }

    @Test func oneFileFromVersionOneMigrates() throws {
        let store = fixtureStore()
        let old = try #require(store.load([String: GameState].self, for: .dailyGames))
        let app = makeApp(store: store)
        #expect(store.data(for: .dailyGames) == nil)
        #expect(store.data(for: .unreadable(.dailyGames)) == nil)

        let solvedDay = DayKey(year: 2026, month: 10, day: 2)
        #expect(app.dailyStatus(solvedDay) == .solved)
        #expect(app.dailyStatus(today18) == .started)
        #expect(app.dailyStatus(DayKey(year: 2026, month: 10, day: 3)) == .notPlayed)

        let inProgress = try #require(app.openDaily(today18))
        #expect(inProgress.state == old[today18.key])
        inProgress.undo()
        #expect(inProgress.state.history.count == 4)

        let solved = try #require(app.openDaily(solvedDay))
        var expected = try #require(old[solvedDay.key])
        expected.history = []
        #expect(solved.state == expected)
        #expect(solved.status == .won)

        // Statuses survive the next launch, which no longer has the old file.
        let next = makeApp(store: store)
        #expect(next.dailyStatus(solvedDay) == .solved)
        #expect(next.dailyStatus(today18) == .started)
    }

    @Test func unreadableOldDailiesAreKeptAside() {
        let store = MemoryStore()
        let junk = Data("{\"version\":1,\"value\":[1]}".utf8)
        store.setData(junk, for: .dailyGames)
        let app = makeApp(store: store)
        #expect(app.dailyStatus(today18) == .today)
        #expect(store.data(for: .unreadable(.dailyGames)) == junk)
    }
}
