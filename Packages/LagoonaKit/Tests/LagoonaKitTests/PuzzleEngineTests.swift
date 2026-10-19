import Foundation
import Testing
@testable import LagoonaKit

/// The classic Wikipedia puzzle, used across tests as a known-unique puzzle.
let samplePuzzle = Board(string: "530070000600195000098000060800060003400803001700020006060000280000419005000080079")
let sampleSolution = Board(string: "534678912672195348198342567859761423426853791713924856961537284287419635345286179")

@Suite("Seeded generator")
struct SeededGeneratorTests {
    @Test func sameSeedSameSequence() {
        var a = SeededGenerator(seed: 42)
        var b = SeededGenerator(seed: 42)
        let first = (0..<20).map { _ in a.next() }
        let second = (0..<20).map { _ in b.next() }
        #expect(first == second)
    }

    @Test func boundedValuesStayInRange() {
        var g = SeededGenerator(seed: 7)
        for _ in 0..<1_000 {
            let v = g.next(below: 9)
            #expect((0..<9).contains(v))
        }
    }

    /// Frozen output: if this changes, every daily puzzle changes.
    @Test func outputIsFrozen() {
        var g = SeededGenerator(seed: 1)
        #expect(g.next() == 0x910A_2DEC_8902_5CC1)
    }
}

@Suite("Solver")
struct SolverTests {
    @Test func samplePuzzleHasExactlyOneSolution() {
        #expect(PuzzleEngine.solutionCount(samplePuzzle, limit: 2) == 1)
    }

    @Test func solvesSamplePuzzle() {
        #expect(PuzzleEngine.solve(samplePuzzle) == sampleSolution)
    }

    @Test func emptyBoardHasMultipleSolutions() {
        #expect(PuzzleEngine.solutionCount(Board(), limit: 2) == 2)
    }

    @Test func contradictoryBoardHasNoSolution() {
        var board = samplePuzzle
        board[2] = 5 // duplicates the 5 in row 1
        #expect(PuzzleEngine.solutionCount(board, limit: 2) == 0)
    }
}

@Suite("Candidates")
struct CandidateTests {
    @Test func candidatesExcludeRowColumnAndBox() {
        let candidates = PuzzleEngine.candidates(samplePuzzle)
        // Row 1 col 3 (index 2): row has 5,3,7; col has 8; box has 5,3,6,9,8.
        #expect(candidates[2] == [1, 2, 4])
        #expect(candidates[0].isEmpty) // filled cells have no candidates
    }
}

@Suite("Grader")
struct GraderTests {
    @Test func gradesSamplePuzzleAndSolvesIt() throws {
        let grade = try #require(PuzzleEngine.grade(samplePuzzle))
        #expect(grade.difficulty <= .medium)
    }

    @Test func nakedSinglesOnlyIsEasy() {
        // The solution with one cell removed needs only a naked single.
        var board = sampleSolution
        board[0] = 0
        #expect(PuzzleEngine.grade(board)?.difficulty == .easy)
    }
}

@Suite("Generator")
struct GeneratorTests {
    @Test func sameSeedSamePuzzle() {
        let a = PuzzleEngine.generate(.medium, seed: 99)
        let b = PuzzleEngine.generate(.medium, seed: 99)
        #expect(a == b)
    }

    @Test func differentSeedsDiffer() {
        let a = PuzzleEngine.generate(.easy, seed: 1)
        let b = PuzzleEngine.generate(.easy, seed: 2)
        #expect(a.givens != b.givens)
    }

    @Test(arguments: Difficulty.allCases)
    func generatedPuzzlesAreValid(_ difficulty: Difficulty) {
        let count = ProcessInfo.processInfo.environment["LAGOONA_SLOW_TESTS"] == nil
            ? difficulty.quickSampleSize : 1_000
        for seed in 0..<UInt64(count) {
            let puzzle = PuzzleEngine.generate(difficulty, seed: seed)
            #expect(puzzle.difficulty == difficulty)
            #expect(puzzle.solution.isCompleteAndValid)
            #expect(PuzzleEngine.solutionCount(puzzle.givens, limit: 2) == 1, "seed \(seed)")
            for i in 0..<81 where puzzle.givens[i] != 0 {
                #expect(puzzle.givens[i] == puzzle.solution[i])
            }
            #expect(PuzzleEngine.grade(puzzle.givens)?.difficulty == difficulty, "seed \(seed)")
        }
    }
}

extension Difficulty {
    var quickSampleSize: Int {
        switch self {
        case .easy, .medium: 40
        case .hard: 20
        case .expert, .master: 4
        }
    }
}
