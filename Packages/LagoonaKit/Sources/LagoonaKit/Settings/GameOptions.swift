/// Gameplay preferences that change how a game behaves. Shared by every game.
public struct GameOptions: Codable, Equatable, Sendable {
    public var highlightMatching: Bool
    public var highlightPeers: Bool
    public var autoRemoveNotes: Bool
    public var instantMistakes: Bool
    /// Only takes effect while `instantMistakes` is on.
    public var mistakeLimit: Bool
    public var showTimer: Bool
    /// A reversible override. The normal play preferences remain intact.
    public var quietMode: Bool
    public var showsTimer: Bool { !quietMode && showTimer }
    public var checksImmediately: Bool { !quietMode && instantMistakes }

    public init(
        highlightMatching: Bool = true,
        highlightPeers: Bool = true,
        autoRemoveNotes: Bool = true,
        instantMistakes: Bool = true,
        mistakeLimit: Bool = true,
        showTimer: Bool = true,
        quietMode: Bool = false
    ) {
        self.highlightMatching = highlightMatching
        self.highlightPeers = highlightPeers
        self.autoRemoveNotes = autoRemoveNotes
        self.instantMistakes = instantMistakes
        self.mistakeLimit = mistakeLimit
        self.showTimer = showTimer
        self.quietMode = quietMode
    }

    public var isMistakeLimitActive: Bool { checksImmediately && mistakeLimit }
}

extension GameOptions {
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = GameOptions()
        self.init(
            highlightMatching: try c.decode(.highlightMatching, default: d.highlightMatching),
            highlightPeers: try c.decode(.highlightPeers, default: d.highlightPeers),
            autoRemoveNotes: try c.decode(.autoRemoveNotes, default: d.autoRemoveNotes),
            instantMistakes: try c.decode(.instantMistakes, default: d.instantMistakes),
            mistakeLimit: try c.decode(.mistakeLimit, default: d.mistakeLimit),
            showTimer: try c.decode(.showTimer, default: d.showTimer),
            quietMode: try c.decode(.quietMode, default: false)
        )
    }
}
