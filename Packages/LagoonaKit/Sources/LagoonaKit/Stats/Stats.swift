import Foundation

/// One finished, lost or abandoned game, kept for stats.
public struct GameRecord: Codable, Equatable, Sendable, Identifiable {
    public enum Outcome: String, Codable, Sendable { case solved, lost, abandoned }

    public var id: UUID
    public var difficulty: Difficulty
    public var daily: DayKey?
    public var outcome: Outcome
    public var elapsed: TimeInterval
    public var mistakes: Int
    public var hintsUsed: Int
    public var finishedAt: Date

    public var usedHint: Bool { hintsUsed > 0 }
    public var isFlawless: Bool { outcome == .solved && mistakes == 0 && !usedHint }
}

public struct Stats: Equatable, Sendable {
    public var solved = 0
    public var lost = 0
    public var abandoned = 0
    public var flawless = 0
    public var dailiesSolved = 0
    /// Fastest solve without hints.
    public var best: TimeInterval?
    /// Mean of every solve, hints included.
    public var average: TimeInterval?
    /// Last 10 solve times, oldest first.
    public var recentTimes: [TimeInterval] = []

    /// solved ÷ (solved + lost + abandoned); nil before any game ends.
    public var winRate: Double? {
        let total = solved + lost + abandoned
        return total == 0 ? nil : Double(solved) / Double(total)
    }

    /// `difficulty` nil means all levels.
    public static func compute(_ records: [GameRecord], difficulty: Difficulty?) -> Stats {
        let relevant = records
            .filter { difficulty == nil || $0.difficulty == difficulty }
            .sorted { $0.finishedAt < $1.finishedAt }
        var stats = Stats()
        let solves = relevant.filter { $0.outcome == .solved }
        stats.solved = solves.count
        stats.lost = relevant.filter { $0.outcome == .lost }.count
        stats.abandoned = relevant.filter { $0.outcome == .abandoned }.count
        stats.flawless = solves.filter(\.isFlawless).count
        stats.dailiesSolved = solves.filter { $0.daily != nil }.count
        stats.best = solves.filter { !$0.usedHint }.map(\.elapsed).min()
        if !solves.isEmpty {
            stats.average = solves.map(\.elapsed).reduce(0, +) / Double(solves.count)
        }
        stats.recentTimes = solves.suffix(10).map(\.elapsed)
        return stats
    }
}
