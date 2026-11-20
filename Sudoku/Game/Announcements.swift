import LagoonaKit
import SwiftUI

/// Spoken feedback for VoiceOver, from the same events that drive animation and haptics.
@MainActor
enum Announcements {
    static func post(_ events: [Feedback], game: GameModel) {
        guard let text = text(for: events, game: game) else { return }
        var message = AttributedString(text)
        // High priority so the key's own updated value doesn't talk over it.
        message.accessibilitySpeechAnnouncementPriority = .high
        AccessibilityNotification.Announcement(message).post()
    }

    static func text(for events: [Feedback], game: GameModel) -> String? {
        if events.contains(.solved) { return "Solved in \(formatElapsed(game.elapsed))" }
        var parts: [String] = []
        for event in events {
            switch event {
            case .mistake:
                parts.append(game.isMistakeLimitActive
                    ? "Incorrect. \(game.mistakes) of \(GameState.mistakeLimit) mistakes"
                    : "Incorrect")
            case let .hint(cell):
                parts.append("Hint: \(game.cell(cell).value) in row \(cell / 9 + 1), column \(cell % 9 + 1)")
            case let .unitsCompleted(stagger, _):
                if let cell = placedCell(events) { parts.append(completed(stagger, around: cell)) }
            case let .mistakesRevealed(cells):
                parts.append("Board full. \(counted(cells.count, "incorrect number"))")
            case .lost:
                parts.append("Game over")
            default:
                break
            }
        }
        return parts.isEmpty ? nil : parts.joined(separator: ". ")
    }

    private static func placedCell(_ events: [Feedback]) -> Int? {
        for event in events {
            if case let .placed(cell) = event { return cell }
            if case let .hint(cell) = event { return cell }
        }
        return nil
    }

    /// "Row complete", "Column and box complete", "Row, column and box complete".
    private static func completed(_ stagger: [Int: Int], around cell: Int) -> String {
        let r = cell / 9, c = cell % 9, b = (r / 3) * 3 + c / 3
        let row = (0..<9).map { r * 9 + $0 }
        let column = (0..<9).map { $0 * 9 + c }
        let box = (0..<9).map { ((b / 3) * 3 + $0 / 3) * 9 + (b % 3) * 3 + $0 % 3 }
        let names = [("row", row), ("column", column), ("box", box)]
            .filter { _, cells in cells.allSatisfy { stagger[$0] != nil } }
            .map(\.0)
        let list = names.count > 1 ? names.dropLast().joined(separator: ", ") + " and " + names.last! : names.first ?? "unit"
        return list.prefix(1).uppercased() + list.dropFirst() + " complete"
    }
}
