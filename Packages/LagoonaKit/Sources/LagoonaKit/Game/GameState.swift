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

    struct Snapshot: Codable, Equatable, Sendable {
        var values: [Int]
        var notes: [UInt16]
        var cell: Int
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
