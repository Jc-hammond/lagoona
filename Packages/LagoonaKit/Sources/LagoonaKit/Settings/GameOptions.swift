/// Gameplay preferences that change how a game behaves. Shared by every game.
public struct GameOptions: Codable, Equatable, Sendable {
    public var highlightMatching: Bool
    public var highlightPeers: Bool
    public var autoRemoveNotes: Bool
    public var instantMistakes: Bool
    /// Only takes effect while `instantMistakes` is on.
    public var mistakeLimit: Bool
    public var showTimer: Bool

    public init(
        highlightMatching: Bool = true,
        highlightPeers: Bool = true,
        autoRemoveNotes: Bool = true,
        instantMistakes: Bool = true,
        mistakeLimit: Bool = true,
        showTimer: Bool = true
    ) {
        self.highlightMatching = highlightMatching
        self.highlightPeers = highlightPeers
        self.autoRemoveNotes = autoRemoveNotes
        self.instantMistakes = instantMistakes
        self.mistakeLimit = mistakeLimit
        self.showTimer = showTimer
    }

    public var isMistakeLimitActive: Bool { instantMistakes && mistakeLimit }
}
