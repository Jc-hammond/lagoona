public enum Difficulty: Int, CaseIterable, Codable, Comparable, Sendable {
    case easy, medium, hard, expert, master

    public static func < (lhs: Difficulty, rhs: Difficulty) -> Bool { lhs.rawValue < rhs.rawValue }

    public var name: String {
        switch self {
        case .easy: "Easy"
        case .medium: "Medium"
        case .hard: "Hard"
        case .expert: "Expert"
        case .master: "Master"
        }
    }

    /// The generator stops removing clues at this count.
    var clueFloor: Int {
        switch self {
        case .easy: 38
        case .medium: 32
        case .hard: 28
        case .expert: 24
        case .master: 22
        }
    }

    /// "Fill in all notes" is offered on Hard and above.
    public var allowsFillAllNotes: Bool { self >= .hard }
}

/// Solving techniques in the order a human would try them.
public enum Technique: Int, Comparable, Codable, Sendable {
    case nakedSingle, hiddenSingle
    case nakedPair, hiddenPair, pointing, claiming, nakedTriple, hiddenTriple
    case xWing, swordfish, xyWing
    /// Needs something past the Expert set (chains and similar).
    case beyond

    public static func < (lhs: Technique, rhs: Technique) -> Bool { lhs.rawValue < rhs.rawValue }

    public var difficulty: Difficulty {
        switch self {
        case .nakedSingle: .easy
        case .hiddenSingle: .medium
        case .nakedPair, .hiddenPair, .pointing, .claiming, .nakedTriple, .hiddenTriple: .hard
        case .xWing, .swordfish, .xyWing: .expert
        case .beyond: .master
        }
    }
}

public struct Grade: Equatable, Sendable {
    public let hardestTechnique: Technique
    public var difficulty: Difficulty { hardestTechnique.difficulty }
}

public struct Puzzle: Hashable, Codable, Sendable {
    public let givens: Board
    public let solution: Board
    public let difficulty: Difficulty

    public init(givens: Board, solution: Board, difficulty: Difficulty) {
        self.givens = givens
        self.solution = solution
        self.difficulty = difficulty
    }
}
