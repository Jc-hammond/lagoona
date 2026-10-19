import LagoonaKit
import UIKit

/// Plays the haptic for each feedback event, if haptics are on.
@MainActor
enum Haptics {
    private static let selection = UISelectionFeedbackGenerator()
    private static let notification = UINotificationFeedbackGenerator()

    static func play(_ haptic: Haptic?) {
        guard let haptic else { return }
        switch haptic {
        case .selection: selection.selectionChanged()
        case .light: UIImpactFeedbackGenerator(style: .light).impactOccurred()
        case .soft: UIImpactFeedbackGenerator(style: .soft).impactOccurred()
        case .medium: UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        case .rigid: UIImpactFeedbackGenerator(style: .rigid).impactOccurred()
        case .warning: notification.notificationOccurred(.warning)
        case .success: notification.notificationOccurred(.success)
        }
    }

    static func play(_ events: [Feedback], enabled: Bool) {
        guard enabled else { return }
        // One haptic per intent: the strongest one wins.
        let priority: [Haptic] = [.success, .warning, .rigid, .medium, .light, .soft, .selection]
        let haptics = events.compactMap(\.haptic)
        play(priority.first(where: haptics.contains))
    }
}
