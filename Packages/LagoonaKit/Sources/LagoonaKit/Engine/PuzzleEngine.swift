/// Pure, deterministic puzzle functions. Same inputs, same outputs, on every device.
public enum PuzzleEngine {
    /// Number of solutions, counting no further than `limit`.
    public static func solutionCount(_ board: Board, limit: Int = 2) -> Int {
        var solver = Solver(board)
        return solver.countSolutions(limit: limit)
    }

    public static func solve(_ board: Board) -> Board? {
        var solver = Solver(board)
        return solver.firstSolution()
    }

    /// The hardest human technique needed, or nil if the board contradicts itself.
    public static func grade(_ board: Board) -> Grade? {
        var solver = LogicalSolver(board)
        return solver.grade()
    }

    /// Digits that don't clash with the row, column or box of each empty cell.
    public static func candidates(_ board: Board) -> [[Int]] {
        (0..<81).map { i in
            guard board[i] == 0 else { return [] }
            let used = Set(Geometry.peers[i].map { board[$0] })
            return (1...9).filter { !used.contains($0) }
        }
    }

    /// A puzzle with exactly one solution whose grade is exactly `difficulty`.
    public static func generate(_ difficulty: Difficulty, seed: UInt64) -> Puzzle {
        var rng = SeededGenerator(seed: seed)
        while true {
            let solution = fullGrid(&rng)
            if let givens = dig(solution, to: difficulty, rng: &rng) {
                return Puzzle(givens: givens, solution: solution, difficulty: difficulty)
            }
        }
    }

    private static func fullGrid(_ rng: inout SeededGenerator) -> Board {
        var orders: [[Int]] = (0..<81).map { _ in
            var digits = Array(1...9)
            rng.shuffle(&digits)
            return digits
        }
        var solver = Solver(Board())
        let grid = solver.firstSolution { orders[$0] }!
        orders.removeAll()
        return grid
    }

    /// Removes clues in symmetric pairs, keeping uniqueness and never exceeding the
    /// target grade; succeeds only if the result grades exactly at the target.
    private static func dig(_ solution: Board, to target: Difficulty, rng: inout SeededGenerator) -> Board? {
        var board = solution
        var order = Array(0...40)
        rng.shuffle(&order)
        for i in order {
            if board.clueCount <= target.clueFloor { break }
            let mirror = 80 - i
            let saved = (board[i], board[mirror])
            board[i] = 0
            board[mirror] = 0
            let keep = solutionCount(board, limit: 2) == 1
                && (grade(board).map { $0.difficulty <= target } ?? false)
            if !keep {
                board[i] = saved.0
                board[mirror] = saved.1
            }
        }
        return grade(board)?.difficulty == target ? board : nil
    }
}
