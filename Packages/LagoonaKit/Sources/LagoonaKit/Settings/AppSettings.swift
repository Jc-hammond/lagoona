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
    /// The day the app was first opened on this device. Not a preference: it's where the
    /// "unplayed dailies" count starts, so earlier days are never shown as owed.
    public var installDay: DayKey?

    public init() {}

    /// The appearance actually in effect (Night forces dark).
    public var effectiveAppearance: Appearance { theme.isAlwaysDark ? .dark : appearance }
}

extension AppSettings {
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.init()
        options = try c.decode(.options, default: options)
        theme = try c.decode(.theme, default: theme)
        appearance = try c.decode(.appearance, default: appearance)
        haptics = try c.decode(.haptics, default: haptics)
        introSeen = try c.decode(.introSeen, default: introSeen)
        installDay = try c.decodeIfPresent(DayKey.self, forKey: .installDay)
    }
}
