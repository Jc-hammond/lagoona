/// What just happened, for the view layer to animate and give haptics.
/// Stagger and ripple maps are cell → steps away, so the view multiplies by its delay.
public enum Feedback: Equatable, Sendable {
    case selected(cell: Int, ripple: [Int: Int])
    case placed(cell: Int)
    case mistake(cell: Int)
    case noteToggled(cell: Int, digit: Int, isOn: Bool)
    case notesCleared(cells: [Int])
    case notesFilled
    case unitsCompleted(stagger: [Int: Int], count: Int)
    case digitUsedUp(Int)
    case hint(cell: Int)
    case removed(cell: Int)
    case undone(cell: Int)
    case mistakesRevealed(cells: [Int])
    case paused
    case resumed
    case solved
    case lost
}

/// Haptic each event should produce; the app maps these to UIKit feedback generators.
public enum Haptic: Equatable, Sendable {
    case selection, light, soft, medium, rigid, warning, success
}

extension Feedback {
    public var haptic: Haptic? {
        switch self {
        case .selected: .selection
        case .placed, .hint: .light
        case .noteToggled, .removed, .undone, .notesFilled: .soft
        case .mistake: .warning
        case let .unitsCompleted(_, count): count > 1 ? .rigid : .medium
        case .solved: .success
        case .notesCleared, .digitUsedUp, .mistakesRevealed, .paused, .resumed, .lost: nil
        }
    }
}
