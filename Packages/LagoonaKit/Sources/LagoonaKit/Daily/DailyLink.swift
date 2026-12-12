import Foundation

/// The only shared puzzle identifier is a calendar date, never board contents.
public extension DayKey {
    var challengeURL: URL { URL(string: "lagoona://daily/\(key)")! }

    init?(challengeURL url: URL) {
        guard url.scheme == "lagoona", url.host == "daily",
              let day = DayKey(key: url.lastPathComponent),
              day.challengeURL.absoluteString == url.absoluteString else { return nil }
        self = day
    }
}

public extension GameResult {
    var shareText: String {
        let title = daily.map { "Lagoona daily · \($0.key)" } ?? "Lagoona"
        let replay = isReplay ? " · Replay" : ""
        let link = daily.map { "\n\($0.challengeURL.absoluteString)" } ?? ""
        let errors = "\(mistakes) mistake" + (mistakes == 1 ? "" : "s")
        let hints = "\(hintsUsed) hint" + (hintsUsed == 1 ? "" : "s")
        return "\(title) · \(puzzle.difficulty.name)\(replay)\nSolved in \(formatElapsed(elapsed)) · \(errors) · \(hints)\(link)"
    }
}
