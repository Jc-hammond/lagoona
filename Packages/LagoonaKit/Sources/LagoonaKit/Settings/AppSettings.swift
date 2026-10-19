import Foundation

public enum ThemeID: String, Codable, CaseIterable, Sendable {
    case lagoon, ink, paper, grape, night

    public var name: String { rawValue.capitalized }
    /// Night is always dark and ignores the appearance setting.
    public var isAlwaysDark: Bool { self == .night }
}

public enum Appearance: String, Codable, CaseIterable, Sendable {
    case system, light, dark
    public var name: String { rawValue.capitalized }
}

public struct AppSettings: Codable, Equatable, Sendable {
    public var options = GameOptions()
    public var theme = ThemeID.lagoon
    public var appearance = Appearance.system
    public var haptics = true
    public var introSeen = false

    public init() {}

    /// The appearance actually in effect (Night forces dark).
    public var effectiveAppearance: Appearance { theme.isAlwaysDark ? .dark : appearance }
}
