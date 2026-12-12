import Foundation

/// Everything needed to restore a game exactly. Codable so it can be saved as JSON.
public struct GameState: Codable, Equatable, Sendable {
    public enum Kind: Codable, Equatable, Sendable {
        case regular
        /// Daily challenge for a calendar day, as `yyyy-MM-dd`.
        case daily(String)
    }

    public enum Status: String, Codable, Sendable {
        case playing, paused, won, lost
    }

    struct CellDelta: Codable, Equatable, Sendable {
        var index: Int
        var value: Int
        var notes: UInt16
    }

    struct Snapshot: Codable, Equatable, Sendable {
        /// Compact delta representation for new moves: only cells whose value or notes changed.
        var changes: [CellDelta]?
        /// Legacy 1.0 full-board snapshot, kept so older saves decode seamlessly.
        var values: [Int]?
        var notes: [UInt16]?
        var cell: Int

        init(changes: [CellDelta], cell: Int) {
            self.changes = changes
            self.values = nil
            self.notes = nil
            self.cell = cell
        }

        init(values: [Int], notes: [UInt16], cell: Int) {
            self.changes = nil
            self.values = values
            self.notes = notes
            self.cell = cell
        }
    }

    public var id: UUID
    public var kind: Kind
    public let puzzle: Puzzle
    var values: [Int]
    var notes: [UInt16]
    var selected: Int
    var notesMode: Bool
    var mistakes: Int
    var hintsLeft: Int
    var usedHint: Bool
    var secondChanceUsed: Bool
    var elapsed: TimeInterval
    var status: Status
    var history: [Snapshot]
    /// Set when the player's numbers led to a different valid solution than the stored one
    /// (only possible if a puzzle ever has more than one). Optional so older saves decode.
    var chosenSolution: Board?

    /// The solution this game is judged against.
    public var solution: Board { chosenSolution ?? puzzle.solution }

    public init(puzzle: Puzzle, kind: Kind = .regular, id: UUID = UUID()) {
        self.id = id
        self.kind = kind
        self.puzzle = puzzle
        values = puzzle.givens.cells
        notes = Array(repeating: 0, count: 81)
        selected = puzzle.givens.cells.firstIndex(of: 0) ?? 0
        notesMode = false
        mistakes = 0
        hintsLeft = GameState.hintsPerGame
        usedHint = false
        secondChanceUsed = false
        elapsed = 0
        status = .playing
        history = []
    }

    public static let hintsPerGame = 3
    public static let mistakeLimit = 3

    public var isFinished: Bool { status == .won || status == .lost }
}

/// `m:ss` under an hour, `h:mm:ss` after.
public func formatElapsed(_ seconds: TimeInterval) -> String {
    let total = max(0, Int(seconds))
    let h = total / 3600, m = (total % 3600) / 60, s = total % 60
    return h > 0
        ? String(format: "%d:%02d:%02d", h, m, s)
        : String(format: "%d:%02d", m, s)
}

extension GameState {
    /// The puzzle is the one thing a game can't be restored without; everything else
    /// falls back to how a fresh game of that puzzle starts.
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let puzzle = try c.decode(Puzzle.self, forKey: .puzzle)
        var s = GameState(puzzle: puzzle, kind: try c.decode(.kind, default: .regular), id: try c.decode(.id, default: UUID()))
        s.values = try c.decode(.values, default: s.values)
        s.notes = try c.decode(.notes, default: s.notes)
        s.selected = try c.decode(.selected, default: s.selected)
        s.notesMode = try c.decode(.notesMode, default: s.notesMode)
        s.mistakes = try c.decode(.mistakes, default: s.mistakes)
        s.hintsLeft = try c.decode(.hintsLeft, default: s.hintsLeft)
        s.usedHint = try c.decode(.usedHint, default: s.usedHint)
        s.secondChanceUsed = try c.decode(.secondChanceUsed, default: s.secondChanceUsed)
        s.elapsed = try c.decode(.elapsed, default: s.elapsed)
        s.status = try c.decode(.status, default: s.status)
        s.history = try c.decode(.history, default: s.history)
        s.chosenSolution = try c.decodeIfPresent(Board.self, forKey: .chosenSolution)
        let shapesOK = s.values.count == 81 && s.notes.count == 81 && (0..<81).contains(s.selected)
        let historyOK = s.history.allSatisfy { snap in
            guard (0..<81).contains(snap.cell) else { return false }
            if let changes = snap.changes {
                return changes.allSatisfy { (0..<81).contains($0.index) && (0...9).contains($0.value) }
            }
            return snap.values?.count == 81 && snap.notes?.count == 81
        }
        guard shapesOK, historyOK else {
            throw DecodingError.dataCorrupted(.init(codingPath: c.codingPath, debugDescription: "board arrays must hold 81 cells"))
        }
        self = s
    }
}
