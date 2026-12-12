import Foundation
import Testing
@testable import LagoonaKit

@MainActor @Suite("Quiet play and daily sharing")
struct QuietAndSharingTests {
    @Test func delayedFeedbackDoesNotGradeEntries() {
        for options in [GameOptions(instantMistakes: false), GameOptions(quietMode: true)] {
            for digit in [4, 5] {
                let game = makeGame(options: options)
                let before = game.remaining(digit)
                game.select(3)
                game.toggleNote(digit)
                game.select(2)
                game.place(digit)
                #expect(game.mistakes == 0 && !game.isMistakeLimitActive)
                #expect(!game.cell(2).isWrongVisible && game.canErase)
                #expect(game.progress > 0 && game.remaining(digit) == before - 1)
                #expect(game.cell(3).notes.isEmpty)
                #expect(game.lastFeedback == [.placed(cell: 2), .notesCleared(cells: [3])])
                game.erase()
                #expect(game.cell(2).value == 0)
            }
        }
    }

    @Test func noUnitCueBeforeFullBoardAndWrongEntriesCanBeFixed() {
        let game = makeGame(nearlySolved([0, 80]), options: GameOptions(quietMode: true))
        game.select(0)
        game.place(sampleSolution[0])
        #expect(game.lastFeedback == [.placed(cell: 0)])
        game.select(80)
        game.place(wrongDigit(at: 80))
        #expect(game.cell(80).isWrongVisible && game.canErase)
        game.place(sampleSolution[80])
        #expect(game.status == .won)
    }

    @Test func quietOverridePersistsWithoutChangingPreferences() {
        let store = MemoryStore()
        let app = makeApp(store: store)
        app.updateSettings { $0.options.quietMode = true }
        let restored = makeApp(store: store)
        #expect(!restored.settings.options.showsTimer && !restored.settings.options.isMistakeLimitActive)
        restored.updateSettings { $0.options.quietMode = false }
        #expect(restored.settings.options == GameOptions())
    }

    @Test func onlyCanonicalDatesOpenAndSharingContainsNoBoard() throws {
        for invalid in ["2026-02-29", "2026-13-01", "2026-1-2", "2026-12-11?x=1", "2026-12-11/extra"] {
            let url = try #require(URL(string: "lagoona://daily/" + invalid))
            #expect(DayKey(challengeURL: url) == nil)
        }
        let app = makeApp()
        let day = try #require(DayKey(challengeURL: app.today.challengeURL))
        let game = try #require(app.openDaily(day))
        solveAll(game)
        let result = try #require(app.lastResult)
        #expect(result.shareText.contains("lagoona://daily/2026-10-18"))
        #expect(!result.shareText.contains(game.puzzle.solution.string))
        #expect(!result.shareText.contains(game.puzzle.givens.string))
    }
}
