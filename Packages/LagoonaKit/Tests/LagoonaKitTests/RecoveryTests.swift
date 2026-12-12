import Foundation
import Testing
@testable import LagoonaKit

private final class RejectingStore: Store, Sendable {
    let base: MemoryStore
    let rejected: StoreKey
    let deletion: Bool

    init(_ base: MemoryStore, rejecting key: StoreKey, deletion: Bool = false) {
        self.base = base
        rejected = key
        self.deletion = deletion
    }

    func data(for key: StoreKey) -> Data? { base.data(for: key) }

    func setData(_ data: Data?, for key: StoreKey) -> Bool {
        guard key != rejected || (data == nil) != deletion else { return false }
        return base.setData(data, for: key)
    }
}

@MainActor @Suite("Upgrade and completion recovery")
struct RecoveryTests {
    @Test func migrationRetriesWithoutOverwritingNewerMoves() throws {
        let base = fixtureStore()
        let key = StoreKey.dailyGame(today18.key)
        let app = makeApp(store: RejectingStore(base, rejecting: key))
        #expect(app.needsSaveRetry)
        #expect(base.data(for: .dailyGames) != nil)
        let game = try #require(app.openDaily(today18))
        #expect(game.canUndo)
        let partial = makeApp(store: RejectingStore(base, rejecting: .startedDailies))
        let daily = try #require(partial.openDaily(today18))
        daily.undo()
        #expect(base.data(for: .dailyGames) != nil)
        let restored = makeApp(store: base)
        #expect(restored.openDaily(today18)?.state == daily.state)
        #expect(base.data(for: .dailyGames) == nil)
        #expect(!restored.needsSaveRetry)
    }

    @Test func interruptedFinishesRecoverExactlyOnce() throws {
        for key in [StoreKey.regularGame, .records, .pendingFinish] {
            let base = MemoryStore()
            base.save(GameState(puzzle: nearlySolved([0])), for: .regularGame)
            let app = makeApp(store: RejectingStore(base, rejecting: key, deletion: key == .pendingFinish), delay: .seconds(60))
            solveAll(try #require(app.regularGame))
            #expect(app.needsSaveRetry)
            #expect(base.data(for: .pendingFinish) != nil)
            for _ in 0..<2 {
                let recovered = makeApp(store: base)
                #expect(recovered.regularGame?.status == .won)
                #expect(recovered.stats(for: nil).solved == 1)
                #expect(base.data(for: .pendingFinish) == nil)
            }
        }
    }

    @Test func winIsImmediateEvenWithDelayedAutosave() throws {
        let store = MemoryStore()
        let app = makeApp(store: store, delay: .seconds(60))
        let game = app.startGame(.easy)
        app.flush()
        solveAll(game)
        let next = makeApp(store: store)
        #expect(!next.hasGameInProgress)
        #expect(next.records.map(\.id) == [game.state.id])
    }

    @Test func replayAndAssistanceUseOneScoringRule() throws {
        let store = MemoryStore()
        let clock = TestClock(noon(2026, 10, 18))
        store.save([today18.key: nearlySolved([0, 1])], for: .releasedDailies)
        let app = makeApp(store: store, clock: clock)
        let game = try #require(app.openDaily(today18))
        game.setOnScreen(true)
        clock.advance(120)
        solveAll(game)
        #expect(app.lastResult?.isFlawless == true)
        game.restart()
        clock.advance(60)
        solveAll(game)
        #expect(app.lastResult?.isReplay == true)
        #expect(app.lastResult?.isNewBest == false)
        #expect(app.lastResult?.deltaVsBest == nil)
        #expect(app.stats(for: nil).best == 120)
        let regular = app.startGame(.easy)
        regular.hint()
        solveAll(regular)
        #expect(app.lastResult?.isFlawless == false)
        #expect(app.stats(for: .easy).flawless == 0)
    }

    @Test func localDayIgnoresPreferredCalendarButHonorsMidnight() {
        let date = DayKey(year: 2026, month: 12, day: 12).date
        for identifier in [Calendar.Identifier.buddhist, .japanese, .islamicUmmAlQura, .gregorian] {
            var calendar = Calendar(identifier: identifier)
            calendar.timeZone = TimeZone(identifier: "America/Denver")!
            let clock = TestClock(date.addingTimeInterval(7 * 3600 - 1))
            let app = AppModel(store: MemoryStore(), clock: clock, calendar: calendar)
            #expect(app.today.key == "2026-12-11")
            #expect(app.isDailyAvailable(app.today))
            clock.advance(1)
            app.refreshDay()
            #expect(app.today.key == "2026-12-12")
            calendar.timeZone = TimeZone(identifier: "Pacific/Honolulu")!
            #expect(DayKey(clock.now, calendar: calendar).key == "2026-12-11")
        }
    }
}
