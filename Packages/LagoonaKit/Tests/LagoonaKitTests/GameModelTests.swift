import Foundation
import Testing
@testable import LagoonaKit

let samplePuzzleMedium = Puzzle(givens: samplePuzzle, solution: sampleSolution, difficulty: .medium)

/// Solution with only the given cells blanked out.
func nearlySolved(_ blanks: [Int], difficulty: Difficulty = .medium) -> Puzzle {
    var givens = sampleSolution
    for i in blanks { givens[i] = 0 }
    return Puzzle(givens: givens, solution: sampleSolution, difficulty: difficulty)
}

@MainActor
func makeGame(
    _ puzzle: Puzzle = samplePuzzleMedium,
    options: GameOptions = GameOptions(),
    clock: TestClock = TestClock()
) -> GameModel {
    GameModel(state: GameState(puzzle: puzzle), options: options, clock: clock)
}

/// A wrong digit for an empty cell of the sample puzzle.
func wrongDigit(at index: Int) -> Int { sampleSolution[index] % 9 + 1 }

@MainActor
@Suite("Game model: placing")
struct PlacingTests {
    @Test func placesCorrectDigit() {
        let game = makeGame()
        game.select(2)
        game.place(4)
        #expect(game.cell(2).value == 4)
        #expect(!game.cell(2).isWrongVisible)
        #expect(game.lastFeedback.contains(.placed(cell: 2)))
    }

    @Test func givensCannotChange() {
        let game = makeGame()
        game.select(0)
        game.place(9)
        #expect(game.cell(0).value == 5)
        #expect(game.cell(0).isGiven)
    }

    @Test func correctDigitsAreLocked() {
        let game = makeGame()
        game.select(2)
        game.place(4)
        game.place(1)
        game.erase()
        #expect(game.cell(2).value == 4)
    }

    @Test func remainingCountsCorrectPlacements() {
        let game = makeGame()
        let before = game.remaining(4)
        game.select(2)
        game.place(4)
        #expect(game.remaining(4) == before - 1)
        game.select(3)
        game.place(4) // wrong: belongs to 6
        #expect(game.remaining(4) == before - 1)
    }

    @Test func selectionHighlights() {
        let game = makeGame()
        game.select(0) // value 5
        #expect(game.cell(0).isSelected)
        #expect(game.cell(1).highlight == .peer)
        #expect(game.cell(9 * 4).highlight == .peer) // same column
        #expect(game.cell(80).highlight == .none)
        let otherFive = (1..<81).first { samplePuzzle[$0] == 5 && Geometry.row($0) != 0 && Geometry.column($0) != 0 && Geometry.box($0) != 0 }!
        #expect(game.cell(otherFive).highlight == .sameDigit)
    }

    @Test func highlightsFollowOptions() {
        let game = makeGame(options: GameOptions(highlightMatching: false, highlightPeers: false))
        game.select(0)
        #expect(game.cell(1).highlight == .none)
        let otherFive = (1..<81).first { samplePuzzle[$0] == 5 && Geometry.row($0) != 0 && Geometry.column($0) != 0 && Geometry.box($0) != 0 }!
        #expect(game.cell(otherFive).highlight == .none)
    }

    @Test func selectionRippleDistances() {
        let game = makeGame()
        game.select(40)
        guard case let .selected(cell, ripple)? = game.lastFeedback.first else { Issue.record("no selection event"); return }
        #expect(cell == 40)
        #expect(ripple[41] == 1)
        #expect(ripple[44] == 4)
        #expect(ripple[30] == 2) // same box, one row up and one column left
        #expect(ripple[0] == nil)
    }

    @Test func movingSelectionClampsAtEdges() {
        let game = makeGame()
        game.select(0)
        game.moveSelection(.left)
        #expect(game.selected == 0)
        game.moveSelection(.down)
        #expect(game.selected == 9)
    }

    @Test func solvingWins() {
        let game = makeGame(nearlySolved([0]))
        game.select(0)
        game.place(5)
        #expect(game.status == .won)
        #expect(game.lastFeedback.contains(.solved))
    }

    @Test func completingUnitsReportsStagger() {
        let game = makeGame(nearlySolved([0, 1, 9]))
        game.select(0)
        game.place(5)
        #expect(!game.lastFeedback.contains { if case .unitsCompleted = $0 { true } else { false } })
        game.select(1)
        game.place(3)
        guard let event = game.lastFeedback.first(where: { if case .unitsCompleted = $0 { true } else { false } }),
              case let .unitsCompleted(stagger, count) = event else { Issue.record("no unit event"); return }
        #expect(count == 2) // row 1 and column 2; box 1 still has a gap
        #expect(stagger[1] == 0)
        #expect(stagger[0] == 1)
        #expect(stagger[8] == 7)
        #expect(stagger[10] == 1)
        #expect(stagger[9] == nil)
    }

    @Test func lastCopyOfDigitIsReported() {
        let game = makeGame(nearlySolved([0, 80]))
        game.select(0)
        game.place(5)
        #expect(game.lastFeedback.contains(.digitUsedUp(5)))
        #expect(game.remaining(5) == 0)
    }
}

@MainActor
@Suite("Game model: mistakes")
struct MistakeTests {
    @Test func wrongDigitCountsAndShows() {
        let game = makeGame()
        game.select(2)
        game.place(wrongDigit(at: 2))
        #expect(game.mistakes == 1)
        #expect(game.cell(2).isWrongVisible)
        #expect(game.lastFeedback.contains(.mistake(cell: 2)))
    }

    @Test func wrongDigitCanBeReplaced() {
        let game = makeGame()
        game.select(2)
        game.place(wrongDigit(at: 2))
        game.place(4)
        #expect(game.cell(2).value == 4)
        #expect(game.mistakes == 1)
    }

    @Test func thirdMistakeLosesAndSecondChanceOnce() {
        let game = makeGame()
        game.select(2)
        for _ in 0..<3 { game.place(wrongDigit(at: 2)); game.erase() }
        #expect(game.status == .lost)
        #expect(game.canUseSecondChance)
        game.useSecondChance()
        #expect(game.status == .playing)
        #expect(game.mistakes == 2)
        game.erase()
        game.place(wrongDigit(at: 2))
        #expect(game.status == .lost)
        #expect(!game.canUseSecondChance)
        game.useSecondChance()
        #expect(game.status == .lost)
    }

    @Test func noLimitMeansNoLoss() {
        let game = makeGame(options: GameOptions(mistakeLimit: false))
        game.select(2)
        for _ in 0..<5 { game.place(wrongDigit(at: 2)); game.erase() }
        #expect(game.mistakes == 5)
        #expect(game.status == .playing)
    }

    @Test func instantOffHidesUntilBoardIsFull() {
        let game = makeGame(nearlySolved([0, 1]), options: GameOptions(instantMistakes: false))
        #expect(!game.isMistakeLimitActive)
        game.select(0)
        game.place(wrongDigit(at: 0))
        #expect(game.mistakes == 0)
        #expect(!game.cell(0).isWrongVisible)
        game.select(1)
        game.place(3)
        #expect(game.cell(0).isWrongVisible)
        #expect(game.lastFeedback.contains(.mistakesRevealed(cells: [0])))
        game.select(0)
        game.place(5)
        #expect(game.status == .won)
    }
}

@MainActor
@Suite("Game model: notes")
struct NotesTests {
    @Test func notesModeTogglesNotes() {
        let game = makeGame()
        game.select(2)
        game.toggleNotesMode()
        game.place(1)
        game.place(2)
        game.place(1)
        #expect(game.cell(2).notes == [2])
        #expect(game.cell(2).value == 0)
    }

    @Test func longPressNotesWithoutMode() {
        let game = makeGame()
        game.select(2)
        game.toggleNote(7)
        #expect(game.cell(2).notes == [7])
        #expect(!game.isNotesMode)
    }

    @Test func correctPlacementClearsPeerNotes() {
        let game = makeGame()
        game.select(3); game.toggleNote(4) // same row as 2
        game.select(11); game.toggleNote(4) // same box as 2
        game.select(78); game.toggleNote(4) // unrelated
        game.select(2)
        game.place(4)
        #expect(game.cell(3).notes.isEmpty)
        #expect(game.cell(11).notes.isEmpty)
        #expect(game.cell(78).notes == [4])
        #expect(game.lastFeedback.contains(.notesCleared(cells: [3, 11])))
    }

    @Test func autoRemoveCanBeOff() {
        let game = makeGame(options: GameOptions(autoRemoveNotes: false))
        game.select(3); game.toggleNote(4)
        game.select(2); game.place(4)
        #expect(game.cell(3).notes == [4])
    }

    @Test func fillAllNotesNeedsHard() {
        let medium = makeGame()
        #expect(!medium.canFillAllNotes)
        medium.fillAllNotes()
        #expect(medium.cell(2).notes.isEmpty)

        let hard = makeGame(Puzzle(givens: samplePuzzle, solution: sampleSolution, difficulty: .hard))
        hard.fillAllNotes()
        let expected = PuzzleEngine.candidates(samplePuzzle)
        for i in 0..<81 { #expect(hard.cell(i).notes == expected[i]) }
        #expect(hard.hintsLeft == 3)
        hard.undo()
        #expect(hard.cell(2).notes.isEmpty)
    }
}

@MainActor
@Suite("Game model: undo, erase, hints")
struct UndoHintTests {
    @Test func undoRestoresButKeepsMistakes() {
        let game = makeGame()
        game.select(2)
        game.place(wrongDigit(at: 2))
        game.select(40)
        game.undo()
        #expect(game.cell(2).value == 0)
        #expect(game.selected == 2)
        #expect(game.mistakes == 1)
    }

    @Test func undoIsUnlimited() {
        let game = makeGame()
        let empties = (0..<81).filter { samplePuzzle[$0] == 0 }
        for i in empties { game.select(i); game.toggleNote(1) }
        for _ in empties { game.undo() }
        #expect(empties.allSatisfy { game.cell($0).notes.isEmpty })
        game.undo() // nothing left: no crash, no change
    }

    @Test func eraseClearsValueAndNotes() {
        let game = makeGame()
        game.select(2)
        game.place(wrongDigit(at: 2))
        game.erase()
        #expect(game.cell(2).value == 0)
        game.toggleNote(3)
        game.erase()
        #expect(game.cell(2).notes.isEmpty)
        #expect(game.lastFeedback.contains(.removed(cell: 2)))
    }

    @Test func hintFillsSelectedCell() {
        let game = makeGame()
        game.select(2)
        game.hint()
        #expect(game.cell(2).value == 4)
        #expect(game.hintsLeft == 2)
        #expect(game.usedHint)
        #expect(game.lastFeedback.contains(.hint(cell: 2)))
    }

    @Test func hintOnGivenPicksFirstUnsolvedCell() {
        let game = makeGame()
        game.select(0)
        game.hint()
        #expect(game.cell(2).value == 4)
        #expect(game.selected == 2)
    }

    @Test func hintFixesWrongCell() {
        let game = makeGame()
        game.select(3)
        game.place(wrongDigit(at: 3))
        game.hint()
        #expect(game.cell(3).value == 6)
    }

    @Test func hintsRunOut() {
        let game = makeGame()
        for _ in 0..<4 { game.select(0); game.hint() }
        #expect(game.hintsLeft == 0)
        let filled = (0..<81).filter { samplePuzzle[$0] == 0 && game.cell($0).value != 0 }
        #expect(filled.count == 3)
    }

    @Test func restartResetsEverything() {
        let clock = TestClock()
        let game = makeGame(clock: clock)
        game.select(2)
        game.place(wrongDigit(at: 2))
        game.hint()
        clock.advance(30)
        game.restart()
        #expect(game.mistakes == 0)
        #expect(game.hintsLeft == 3)
        #expect(!game.usedHint)
        #expect(game.cell(2).value == 0)
        #expect(game.elapsed == 0)
        game.undo()
        #expect(game.cell(2).value == 0)
    }
}

@MainActor
@Suite("Game model: timer")
struct TimerTests {
    @Test func countsOnlyWhileVisibleAndUncovered() {
        let clock = TestClock()
        let game = makeGame(clock: clock)
        clock.advance(10)
        #expect(game.elapsed == 10)
        game.pause()
        clock.advance(100)
        #expect(game.elapsed == 10)
        game.resume()
        clock.advance(5)
        game.setAppActive(false)
        clock.advance(100)
        game.setAppActive(true)
        clock.advance(5)
        game.setSheetPresented(true)
        clock.advance(100)
        game.setSheetPresented(false)
        game.setOnScreen(false)
        clock.advance(100)
        game.setOnScreen(true)
        #expect(game.elapsed == 20)
    }

    @Test func stopsWhenWon() {
        let clock = TestClock()
        let game = makeGame(nearlySolved([0]), clock: clock)
        clock.advance(7)
        game.select(0)
        game.place(5)
        clock.advance(100)
        #expect(game.elapsed == 7)
    }

    @Test func pausingBlocksInput() {
        let game = makeGame()
        game.select(2)
        game.pause()
        game.select(40)
        game.moveSelection(.right)
        game.toggleNotesMode()
        game.place(4)
        #expect(game.selected == 2)
        #expect(!game.isNotesMode)
        #expect(game.cell(2).value == 0)
        #expect(game.status == .paused)
        #expect(!game.isTimerRunning)
        #expect(!game.canUndo)
        #expect(!game.canErase)
        #expect(!game.canHint)
    }

    @Test func toolAvailabilityAndCompactUndoHistory() throws {
        let game = makeGame()
        #expect(!game.canUndo)
        #expect(game.canHint)

        // Given cell cannot be erased.
        game.select(0)
        #expect(!game.canErase)

        // Place a note in a peer, then place the correct digit (auto-clears peer note).
        game.select(3); game.toggleNote(4)
        #expect(game.canUndo)
        #expect(game.canErase)
        game.select(2)
        #expect(!game.canErase) // empty cell
        game.place(4)
        #expect(game.cell(3).notes.isEmpty)
        #expect(!game.canErase) // correct placement is locked

        // Undo restores both the placed digit AND the auto-cleared peer note.
        game.undo()
        #expect(game.cell(2).value == 0)
        #expect(game.cell(3).notes == [4])

        // Compact delta encoding stays small across many moves.
        let encoded = try JSONEncoder().encode(game.state)
        #expect(encoded.count < 2_500)
    }

    @Test func formatsTime() {
        #expect(formatElapsed(59) == "0:59")
        #expect(formatElapsed(252) == "4:12")
        #expect(formatElapsed(3_600) == "1:00:00")
        #expect(formatElapsed(3_725) == "1:02:05")
    }
}

/// A puzzle with exactly two solutions: the sample solution with a swappable
/// "deadly rectangle" blanked out, so the four cells can be filled either way.
func twoSolutionPuzzle() -> (puzzle: Puzzle, alternate: Board, cells: [Int]) {
    let s = sampleSolution
    for r1 in 0..<9 { for r2 in (r1 + 1)..<9 { for c1 in 0..<9 { for c2 in (c1 + 1)..<9 {
        let sameBand = r1 / 3 == r2 / 3, sameStack = c1 / 3 == c2 / 3
        guard sameBand != sameStack else { continue } // the rectangle must span exactly two boxes
        let a = r1 * 9 + c1, b = r1 * 9 + c2, c = r2 * 9 + c1, d = r2 * 9 + c2
        guard s[a] == s[d], s[b] == s[c], s[a] != s[b] else { continue }
        var givens = s
        for i in [a, b, c, d] { givens[i] = 0 }
        guard PuzzleEngine.solutionCount(givens, limit: 3) == 2 else { continue }
        var alternate = s
        alternate[a] = s[b]; alternate[b] = s[a]; alternate[c] = s[d]; alternate[d] = s[c]
        return (Puzzle(givens: givens, solution: s, difficulty: .easy), alternate, [a, b, c, d])
    }}}}
    fatalError("no deadly rectangle in the sample solution")
}

@MainActor
@Suite("Game model: puzzles with more than one solution")
struct MultipleSolutionTests {
    @Test func theOtherValidSolutionIsAcceptedAndWins() {
        let (puzzle, alternate, cells) = twoSolutionPuzzle()
        let game = makeGame(puzzle)
        for i in cells {
            game.select(i)
            game.place(alternate[i])
            #expect(!game.cell(i).isWrongVisible, "cell \(i) fits a valid solution")
        }
        #expect(game.mistakes == 0)
        #expect(game.status == .won)
    }

    @Test func choosingOneSolutionMakesTheRestFollowIt() {
        let (puzzle, alternate, cells) = twoSolutionPuzzle()
        let game = makeGame(puzzle)
        game.select(cells[0])
        game.place(alternate[cells[0]])
        // Now the stored solution's value no longer fits the second cell.
        game.select(cells[1])
        game.place(sampleSolution[cells[1]])
        #expect(game.mistakes == 1)
        game.erase()
        game.hint() // the hint follows the chosen solution
        #expect(game.cell(cells[1]).value == alternate[cells[1]])
    }

    @Test func choiceSurvivesSaveAndRestore() throws {
        let (puzzle, alternate, cells) = twoSolutionPuzzle()
        let game = makeGame(puzzle)
        game.select(cells[0])
        game.place(alternate[cells[0]])
        let data = try JSONEncoder().encode(game.state)
        let restored = makeGame(puzzle)
        let decoded = try JSONDecoder().decode(GameState.self, from: data)
        let model = GameModel(state: decoded, options: GameOptions(), clock: TestClock())
        _ = restored
        for i in cells.dropFirst() { model.select(i); model.place(alternate[i]) }
        #expect(model.status == .won)
        #expect(model.mistakes == 0)
    }
}
