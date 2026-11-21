import Foundation
import Testing
@testable import LagoonaKit

/// JSON written by the 1.0 code (build 4), frozen. Never regenerate these: they stand for
/// what testers and players already have on disk.
func fixture(_ key: StoreKey) -> Data {
    let url = Bundle.module.url(forResource: key.fileName, withExtension: "json", subdirectory: "Fixtures/v1")!
    return try! Data(contentsOf: url)
}

let fixtureKeys: [StoreKey] = [.settings, .records, .regularGame, .dailyGames, .releasedDailies, .supply]

func fixtureStore() -> MemoryStore {
    let store = MemoryStore()
    for key in fixtureKeys { store.setData(fixture(key), for: key) }
    return store
}

/// Edits the saved value inside an envelope as plain JSON.
func editing(_ data: Data, _ change: (inout [String: Any]) -> Void) -> Data {
    var envelope = try! JSONSerialization.jsonObject(with: data) as! [String: Any]
    var value = envelope["value"] as! [String: Any]
    change(&value)
    envelope["value"] = value
    return try! JSONSerialization.data(withJSONObject: envelope)
}

@MainActor
@Suite("Storage: 1.0 saves")
struct FrozenFixtureTests {
    @Test func everyFixtureIsVersionOne() {
        let store = fixtureStore()
        guard case .loaded(_, version: 1) = store.loadResult(AppSettings.self, for: .settings) else {
            Issue.record("settings"); return
        }
        guard case .loaded(_, version: 1) = store.loadResult([GameRecord].self, for: .records) else {
            Issue.record("records"); return
        }
    }

    @Test func settingsLoad() throws {
        let settings = try #require(fixtureStore().load(AppSettings.self, for: .settings))
        #expect(settings.theme == .grape)
        #expect(settings.appearance == .dark)
        #expect(!settings.haptics)
        #expect(settings.introSeen)
        #expect(settings.options == GameOptions(autoRemoveNotes: false, showTimer: false))
    }

    @Test func recordsLoad() throws {
        let records = try #require(fixtureStore().load([GameRecord].self, for: .records))
        #expect(records.count == 2)
        #expect(records[0].id == UUID(uuidString: "1F0E749B-3548-4280-900F-CE25ACBEBEDB"))
        #expect(records[0].outcome == .abandoned)
        #expect(records[0].difficulty == .easy)
        #expect(records[0].daily == nil)
        #expect(records[0].elapsed == 30)
        #expect(records[1].outcome == .solved)
        #expect(records[1].difficulty == .hard)
        #expect(records[1].daily == DayKey(year: 2026, month: 10, day: 2))
        #expect(records[1].elapsed == 240)
        #expect(records[1].mistakes == 0 && records[1].hintsUsed == 0)
        #expect(records[1].finishedAt == Date(timeIntervalSinceReferenceDate: 814_017_965))
    }

    @Test func regularGameLoads() throws {
        let game = try #require(fixtureStore().load(GameState.self, for: .regularGame))
        #expect(game.id == UUID(uuidString: "1FF8465E-01BB-4DF8-9518-E05F83912CA9"))
        #expect(game.kind == .regular)
        #expect(game.puzzle.difficulty == .medium)
        #expect(game.puzzle.givens.string == "000020300086079050000000701300100089060235070410007003803000000090680230002050000")
        #expect(game.status == .playing)
        #expect(game.mistakes == 1)
        #expect(game.hintsLeft == 2 && game.usedHint)
        #expect(game.elapsed == 95)
        #expect(game.selected == 3)
        #expect(game.history.count == 7)
        #expect(game.notes[1] == Mask.bit(3) | Mask.bit(5))
        #expect(game.notes[2] == Mask.bit(7))
        #expect(game.chosenSolution == nil)
    }

    @Test func dailyGamesLoad() throws {
        let games = try #require(fixtureStore().load([String: GameState].self, for: .dailyGames))
        #expect(Set(games.keys) == ["2026-10-02", "2026-10-18"])
        let solved = try #require(games["2026-10-02"])
        #expect(solved.kind == .daily("2026-10-02"))
        #expect(solved.status == .won)
        #expect(solved.elapsed == 240)
        #expect(solved.history.count == 54)
        let today = try #require(games["2026-10-18"])
        #expect(today.status == .playing)
        #expect(today.mistakes == 1)
        #expect(today.elapsed == 61)
        #expect(today.history.count == 5)
        #expect(today.notes[0] == Mask.bit(1) | Mask.bit(9))
    }

    @Test func releasedDailiesAndSupplyLoad() throws {
        let store = fixtureStore()
        let dailies = try #require(store.load([String: Puzzle].self, for: .releasedDailies))
        let games = try #require(store.load([String: GameState].self, for: .dailyGames))
        #expect(Set(dailies.keys) == ["2026-10-02", "2026-10-18"])
        for (key, puzzle) in dailies { #expect(games[key]?.puzzle == puzzle) }
        #expect(dailies["2026-10-18"] == DailyChallenges.generate(for: DayKey(year: 2026, month: 10, day: 18)))
        let supply = try #require(store.load([Difficulty: [Puzzle]].self, for: .supply))
        #expect(Set(supply.keys) == Set(Difficulty.allCases))
        #expect(supply.values.allSatisfy { $0.count == 2 })
    }

    @Test func appStartsFromFixtures() throws {
        let store = fixtureStore()
        let expected = try #require(store.load(GameState.self, for: .regularGame))
        let app = makeApp(store: store)
        #expect(app.settings.theme == .grape)
        #expect(app.settings.installDay == DailyChallenges.firstDay) // a 1.0 install keeps its count
        #expect(app.records.count == 2)
        let game = try #require(app.regularGame)
        #expect(game.state == expected)
        #expect(game.elapsed == 95)
        #expect(app.isReady(.master))
    }
}

@MainActor
@Suite("Storage: forward compatibility")
struct ForwardCompatibilityTests {
    @Test func missingKeysTakeDefaults() throws {
        let store = MemoryStore()
        store.setData(editing(fixture(.settings)) { value in
            value["haptics"] = nil
            var options = value["options"] as! [String: Any]
            options["showTimer"] = nil
            value["options"] = options
        }, for: .settings)
        let settings = try #require(store.load(AppSettings.self, for: .settings))
        #expect(settings.haptics) // default
        #expect(settings.options.showTimer) // default
        #expect(settings.theme == .grape && !settings.options.autoRemoveNotes) // kept

        store.setData(editing(fixture(.regularGame)) { value in
            value["history"] = nil
            value["notesMode"] = nil
            value["secondChanceUsed"] = nil
        }, for: .regularGame)
        let game = try #require(store.load(GameState.self, for: .regularGame))
        #expect(game.history.isEmpty)
        #expect(game.mistakes == 1 && game.elapsed == 95)

        var records = try JSONSerialization.jsonObject(with: fixture(.records)) as! [String: Any]
        var list = records["value"] as! [[String: Any]]
        list[1]["hintsUsed"] = nil
        records["value"] = list
        store.setData(try JSONSerialization.data(withJSONObject: records), for: .records)
        let loaded = try #require(store.load([GameRecord].self, for: .records))
        #expect(loaded[1].hintsUsed == 0 && loaded[1].elapsed == 240)
    }

    @Test func unknownKeysAreIgnored() throws {
        let store = MemoryStore()
        let original = try #require(fixtureStore().load(GameState.self, for: .regularGame))
        store.setData(editing(fixture(.regularGame)) { $0["addedIn11"] = ["anything": 1] }, for: .regularGame)
        #expect(store.load(GameState.self, for: .regularGame) == original)
        store.setData(editing(fixture(.settings)) { $0["sound"] = true }, for: .settings)
        #expect(store.load(AppSettings.self, for: .settings)?.theme == .grape)
    }

    @Test func unreadableSaveIsKeptAsideAndAppStartsFresh() throws {
        let store = MemoryStore()
        let garbage = Data("{\"version\":1,\"value\":{\"theme\":42}}".utf8)
        let notJSON = Data("not json".utf8)
        store.setData(garbage, for: .settings)
        store.setData(notJSON, for: .records)
        store.setData(editing(fixture(.regularGame)) { $0["values"] = [1, 2, 3] }, for: .regularGame)

        let app = makeApp(store: store)
        var fresh = AppSettings()
        fresh.installDay = app.today
        #expect(app.settings == fresh)
        #expect(app.records.isEmpty)
        #expect(app.regularGame == nil)
        #expect(store.data(for: .unreadable(.settings)) == garbage)
        #expect(store.data(for: .unreadable(.records)) == notJSON)
        #expect(store.data(for: .unreadable(.regularGame)) != nil)

        // The next save replaces the live file but never the copy kept aside.
        app.updateSettings { $0.haptics = false }
        #expect(store.load(AppSettings.self, for: .settings)?.haptics == false)
        store.setData(notJSON, for: .settings)
        _ = makeApp(store: store)
        #expect(store.data(for: .unreadable(.settings)) == garbage)
    }

    @Test func missingIsNotUnreadable() {
        let store = MemoryStore()
        guard case .missing = store.loadResult(AppSettings.self, for: .settings) else { Issue.record(); return }
        #expect(store.data(for: .unreadable(.settings)) == nil)
    }
}
