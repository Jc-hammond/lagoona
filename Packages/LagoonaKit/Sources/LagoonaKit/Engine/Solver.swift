/// Brute-force backtracking solver used to prove uniqueness and to fill grids.
struct Solver {
    private var cells: [Int]
    private var rowUsed = [UInt16](repeating: 0, count: 9)
    private var columnUsed = [UInt16](repeating: 0, count: 9)
    private var boxUsed = [UInt16](repeating: 0, count: 9)
    private(set) var isValid = true

    init(_ board: Board) {
        cells = board.cells
        for i in 0..<81 where cells[i] != 0 {
            let bit = Mask.bit(cells[i])
            let r = Geometry.row(i), c = Geometry.column(i), b = Geometry.box(i)
            if (rowUsed[r] | columnUsed[c] | boxUsed[b]) & bit != 0 { isValid = false }
            rowUsed[r] |= bit; columnUsed[c] |= bit; boxUsed[b] |= bit
        }
    }

    private func options(_ i: Int) -> UInt16 {
        Mask.all & ~(rowUsed[Geometry.row(i)] | columnUsed[Geometry.column(i)] | boxUsed[Geometry.box(i)])
    }

    private mutating func set(_ i: Int, _ digit: Int) {
        let bit = Mask.bit(digit)
        cells[i] = digit
        rowUsed[Geometry.row(i)] |= bit; columnUsed[Geometry.column(i)] |= bit; boxUsed[Geometry.box(i)] |= bit
    }

    private mutating func clear(_ i: Int) {
        let bit = ~Mask.bit(cells[i])
        rowUsed[Geometry.row(i)] &= bit; columnUsed[Geometry.column(i)] &= bit; boxUsed[Geometry.box(i)] &= bit
        cells[i] = 0
    }

    /// The empty cell with the fewest options, or nil when the grid is full.
    private func mostConstrainedCell() -> (index: Int, options: UInt16)? {
        var best: (Int, UInt16)?
        var bestCount = 10
        for i in 0..<81 where cells[i] == 0 {
            let o = options(i)
            let n = Mask.count(o)
            if n < bestCount {
                best = (i, o); bestCount = n
                if n <= 1 { break }
            }
        }
        return best
    }

    /// Counts solutions, stopping early at `limit`.
    mutating func countSolutions(limit: Int) -> Int {
        guard isValid else { return 0 }
        var found = 0
        count(&found, limit: limit)
        return found
    }

    private mutating func count(_ found: inout Int, limit: Int) {
        guard let (i, opts) = mostConstrainedCell() else { found += 1; return }
        for d in 1...9 where opts & Mask.bit(d) != 0 {
            set(i, d)
            count(&found, limit: limit)
            clear(i)
            if found >= limit { return }
        }
    }

    /// First solution found, trying digits in `order(cell)` at each step.
    mutating func firstSolution(order: (Int) -> [Int] = { _ in Array(1...9) }) -> Board? {
        guard isValid else { return nil }
        return search(order) ? Board(cells: cells) : nil
    }

    private mutating func search(_ order: (Int) -> [Int]) -> Bool {
        guard let (i, opts) = mostConstrainedCell() else { return true }
        for d in order(i) where opts & Mask.bit(d) != 0 {
            set(i, d)
            if search(order) { return true }
            clear(i)
        }
        return false
    }
}
