import Foundation
import Observation
import os

/// A placement that fit a second valid solution. Generated puzzles are checked for exactly
/// one, so each of these is a bug report kept on the device for diagnosis.
struct AlternateSolutionReport: Codable, Equatable, Sendable {
    var givens: String
    var cell: Int
    var digit: Int
    var difficulty: Difficulty
    var daily: String?
    var at: Date

    static let limit = 20
}

private let puzzleLog = Logger(subsystem: "com.connorHammond.Sudoku", category: "puzzle")

/// Summary shown on the results screen.
public struct GameResult: Equatable, Sendable {
    public let puzzle: Puzzle
    public let daily: DayKey?
    public let elapsed: TimeInterval
    public let mistakes: Int
    public let hintsUsed: Int
    /// Best hint-free time before this game, if any.
    public let previousBest: TimeInterval?

    public var isNewBest: Bool {
        hintsUsed == 0 && (previousBest.map { elapsed < $0 } ?? true)
    }

    /// Negative when faster than the previous best.
    public var deltaVsBest: TimeInterval? { previousBest.map { elapsed - $0 } }
}

/// The whole app's state: the game in progress, dailies, records and settings.
/// Views and tests both go through this one object.
@MainActor
@Observable
public final class AppModel {
    public private(set) var settings: AppSettings
    /// The regular (non-daily) game, finished or not.
    public private(set) var regularGame: GameModel?
    /// The daily game currently open, if any.
    public private(set) var openDailyGame: GameModel?
    public private(set) var records: [GameRecord]
    /// Set when a game is solved, for the results screen.
    public private(set) var lastResult: GameResult?

    /// Dailies started but not solved; each game itself is saved under its own key.
    private var startedDailies: Set<String>
    /// The day as of the last `refreshDay()`. Views showing `today` depend on it, so they
    /// re-render when the day rolls over instead of showing yesterday's daily.
    private var observedDay: DayKey
    /// Not observed: filled lazily, sometimes while a view reads it.
    @ObservationIgnored private var releasedDailies: [String: Puzzle]

    @ObservationIgnored private let store: Store
    @ObservationIgnored private let clock: GameClock
    @ObservationIgnored private let calendar: Calendar
    @ObservationIgnored private let saveDelay: Duration
    @ObservationIgnored private let supply: PuzzleSupply
    @ObservationIgnored private var pendingSaves: [StoreKey: Task<Void, Never>] = [:]
    @ObservationIgnored private var pendingWrites: [StoreKey: () -> Void] = [:]

    public init(
        store: Store,
        clock: GameClock = SystemClock(),
        calendar: Calendar = .autoupdatingCurrent,
        seed: @escaping @Sendable () -> UInt64 = { UInt64.random(in: .min ... .max) },
        saveDelay: Duration = .milliseconds(400)
    ) {
        self.store = store
        self.clock = clock
        self.calendar = calendar
        self.saveDelay = saveDelay
        observedDay = DayKey(clock.now, calendar: calendar)
        supply = PuzzleSupply(store: store, seed: seed)
        let savedSettings = store.load(AppSettings.self, for: .settings)
        settings = savedSettings ?? AppSettings()
        records = store.load([GameRecord].self, for: .records) ?? []
        startedDailies = Set(store.load([String].self, for: .startedDailies) ?? [])
        releasedDailies = store.load([String: Puzzle].self, for: .releasedDailies) ?? [:]
        if let saved = store.load(GameState.self, for: .regularGame) {
            regularGame = makeModel(saved)
        }
        migrateDailyGames()
        if settings.installDay == nil {
            // An install that predates this (it has saved data but no day) keeps counting
            // from the first daily, as it always has.
            let isNew = savedSettings == nil && records.isEmpty && startedDailies.isEmpty
            settings.installDay = isNew ? observedDay : DailyChallenges.firstDay
            store.save(settings, for: .settings)
        }
    }

    /// 1.0 kept every daily, undo history and all, in one file rewritten on every move.
    /// Moves each into its own file. Safe to repeat if interrupted: the old file goes last.
    private func migrateDailyGames() {
        guard store.data(for: .dailyGames) != nil else { return }
        // If it won't decode, `load` has already kept a copy aside.
        if let old = store.load([String: GameState].self, for: .dailyGames) {
            for (key, var state) in old {
                if state.status == .won { state.history = [] }
                store.save(state, for: .dailyGame(key))
                if Self.isStarted(state) { startedDailies.insert(key) }
            }
            store.save(startedDailies.sorted(), for: .startedDailies)
        }
        store.remove(.dailyGames)
    }

    /// What the calendar shows as "started": touched, and not yet solved.
    private static func isStarted(_ state: GameState) -> Bool {
        state.status != .won && (!state.history.isEmpty || state.mistakes > 0)
    }

    // MARK: - Regular games

    /// True when a regular game would be lost by starting another.
    public var hasGameInProgress: Bool {
        guard let game = regularGame else { return false }
        return !game.state.isFinished || game.status == .lost
    }

    /// Starts a regular game, recording the old one as abandoned (or lost) if unfinished.
    @discardableResult
    public func startGame(_ difficulty: Difficulty) -> GameModel {
        begin(supply.take(difficulty))
    }

    /// Like `startGame`, but never generates on the main thread.
    @discardableResult
    public func startGameWhenReady(_ difficulty: Difficulty) async -> GameModel {
        begin(await supply.takeAsync(difficulty))
    }

    /// Whether `difficulty` can start instantly from the ready queue.
    public func isReady(_ difficulty: Difficulty) -> Bool { supply.readyCount(difficulty) > 0 }

    private func begin(_ puzzle: Puzzle) -> GameModel {
        if let old = regularGame { recordLeaving(old.state) }
        let game = makeModel(GameState(puzzle: puzzle))
        regularGame = game
        scheduleSave(.regularGame) { [store] in store.save(game.state, for: .regularGame) }
        Task { await supply.refill() }
        return game
    }

    /// Generate the ready-puzzle queue in the background.
    public func prepareSupply() async { await supply.refill() }

    // MARK: - Dailies

    public var today: DayKey {
        _ = observedDay // the observation dependency; the value always comes from the clock
        return DayKey(clock.now, calendar: calendar)
    }

    /// Call when the day may have changed (the app becomes active, the system reports a day
    /// or significant time change). Views that read `today` update if it did.
    public func refreshDay() {
        let day = DayKey(clock.now, calendar: calendar)
        if day != observedDay { observedDay = day }
    }

    public var firstDailyDay: DayKey { DailyChallenges.firstDay }

    /// The daily puzzle for `day`; saved permanently the first time it's asked for.
    public func dailyPuzzle(for day: DayKey) -> Puzzle {
        if let stored = releasedDailies[day.key] { return stored }
        let puzzle = DailyChallenges.generate(for: day)
        releasedDailies[day.key] = puzzle
        store.save(releasedDailies, for: .releasedDailies)
        return puzzle
    }

    public func isDailyAvailable(_ day: DayKey) -> Bool {
        day >= DailyChallenges.firstDay && day <= today
    }

    /// Opens (or resumes) the daily for `day`. Nil for days without a daily yet.
    @discardableResult
    public func openDaily(_ day: DayKey) -> GameModel? {
        guard isDailyAvailable(day) else { return nil }
        if let open = openDailyGame, open.state.kind == .daily(day.key) { return open }
        flushSave(.dailyGame(day.key)) // a debounced save from the last time it was open
        let state = store.load(GameState.self, for: .dailyGame(day.key))
            ?? GameState(puzzle: dailyPuzzle(for: day), kind: .daily(day.key))
        let game = makeModel(state)
        openDailyGame = game
        return game
    }

    public func closeDaily() { openDailyGame = nil }

    public func dailyStatus(_ day: DayKey) -> DailyStatus {
        if day < DailyChallenges.firstDay { return .unavailable }
        if day > today { return .future }
        if isDailySolved(day) { return .solved }
        if startedDailies.contains(day.key) { return .started }
        return day == today ? .today : .notPlayed
    }

    public func isDailySolved(_ day: DayKey) -> Bool { dailySolve(day) != nil }

    /// The solve that counts for `day` (the first), with its time, mistakes and hints.
    public func dailySolve(_ day: DayKey) -> GameRecord? {
        records.first { $0.daily == day && $0.outcome == .solved }
    }

    /// The first day that counts as "unplayed": the install day, never before the first daily.
    /// Earlier dailies stay playable; they just aren't counted as owed.
    public var firstCountedDaily: DayKey {
        max(DailyChallenges.firstDay, settings.installDay ?? DailyChallenges.firstDay)
    }

    /// Days in `month` from the install day to today that haven't been touched.
    public func unplayedDailies(inMonthOf month: DayKey) -> Int {
        let first = month.firstOfMonth
        return (0..<first.daysInMonth)
            .map { first.adding(days: $0) }
            .filter { $0 >= firstCountedDaily && [.notPlayed, .today].contains(dailyStatus($0)) }
            .count
    }

    // MARK: - Stats

    public func stats(for difficulty: Difficulty?) -> Stats {
        Stats.compute(records, difficulty: difficulty)
    }

    public var hasPlayedMaster: Bool { records.contains { $0.difficulty == .master } }

    // MARK: - Settings

    public func updateSettings(_ change: (inout AppSettings) -> Void) {
        change(&settings)
        regularGame?.update(options: settings.options)
        openDailyGame?.update(options: settings.options)
        store.save(settings, for: .settings)
    }

    // MARK: - Lifecycle

    public func setAppActive(_ active: Bool) {
        if active { refreshDay() }
        regularGame?.setAppActive(active)
        openDailyGame?.setAppActive(active)
        if !active { flush() }
    }

    /// Writes every pending save now.
    public func flush() {
        for task in pendingSaves.values { task.cancel() }
        pendingSaves.removeAll()
        let writes = pendingWrites
        pendingWrites.removeAll()
        for write in writes.values { write() }
    }

    // MARK: - Wiring

    private func makeModel(_ state: GameState) -> GameModel {
        let game = GameModel(state: state, options: settings.options, clock: clock)
        game.setOnScreen(false)
        game.onChange = { [weak self] state in self?.gameChanged(state) }
        game.onFinish = { [weak self] state in self?.gameFinished(state) }
        game.onWillRestart = { [weak self] state in self?.recordLeaving(state, restarting: true) }
        game.onAlternateSolution = { [weak self, weak game] cell, digit in
            guard let self, let game else { return }
            recordAlternateSolution(game.state, cell: cell, digit: digit)
        }
        return game
    }

    private func recordAlternateSolution(_ state: GameState, cell: Int, digit: Int) {
        let givens = state.puzzle.givens.string
        puzzleLog.fault("Second solution: \(digit) at cell \(cell) in \(givens, privacy: .public)")
        var reports = store.load([AlternateSolutionReport].self, for: .alternateSolutions) ?? []
        reports.append(AlternateSolutionReport(
            givens: givens, cell: cell, digit: digit, difficulty: state.puzzle.difficulty,
            daily: dailyDay(state)?.key, at: clock.now
        ))
        store.save(Array(reports.suffix(AlternateSolutionReport.limit)), for: .alternateSolutions)
    }

    private func gameChanged(_ state: GameState) {
        switch state.kind {
        case .regular:
            // A replaced game's late callbacks must never overwrite the current save.
            guard regularGame?.state.id == state.id else { return }
            scheduleSave(.regularGame) { [store] in store.save(state, for: .regularGame) }
        case let .daily(key):
            // Only this day's game is written; the index changes only when "started" does.
            let started = Self.isStarted(state)
            if started != startedDailies.contains(key) {
                if started { startedDailies.insert(key) } else { startedDailies.remove(key) }
                store.save(startedDailies.sorted(), for: .startedDailies)
            }
            scheduleSave(.dailyGame(key)) { [store] in store.save(state, for: .dailyGame(key)) }
        }
    }

    private func gameFinished(_ state: GameState) {
        guard state.status == .won else { return }
        let day = dailyDay(state)
        let previousBest = stats(for: state.puzzle.difficulty).best
        let elapsed = currentElapsed(state)
        lastResult = GameResult(
            puzzle: Puzzle(givens: state.puzzle.givens, solution: state.solution, difficulty: state.puzzle.difficulty), daily: day, elapsed: elapsed, mistakes: state.mistakes,
            hintsUsed: GameState.hintsPerGame - state.hintsLeft, previousBest: previousBest
        )
        // A daily counts once, however many times it's replayed.
        if let day, isDailySolved(day) { return }
        appendRecord(state, outcome: .solved)
    }

    /// Regular games only: leaving unfinished is abandoning; leaving after losing is a loss.
    private func recordLeaving(_ state: GameState, restarting: Bool = false) {
        guard state.kind == .regular else { return }
        switch state.status {
        case .lost: appendRecord(state, outcome: .lost)
        case .playing, .paused:
            if !restarting { appendRecord(state, outcome: .abandoned) }
        case .won: break
        }
    }

    private func appendRecord(_ state: GameState, outcome: GameRecord.Outcome) {
        records.append(GameRecord(
            id: UUID(), difficulty: state.puzzle.difficulty, daily: dailyDay(state), outcome: outcome,
            elapsed: currentElapsed(state), mistakes: state.mistakes,
            hintsUsed: GameState.hintsPerGame - state.hintsLeft, finishedAt: clock.now
        ))
        store.save(records, for: .records)
    }

    private func currentElapsed(_ state: GameState) -> TimeInterval {
        for game in [regularGame, openDailyGame].compactMap({ $0 }) where game.state.id == state.id {
            return game.elapsed
        }
        return state.elapsed
    }

    private func dailyDay(_ state: GameState) -> DayKey? {
        if case let .daily(key) = state.kind { return DayKey(key: key) }
        return nil
    }

    /// Writes `key`'s pending save now, if there is one.
    private func flushSave(_ key: StoreKey) {
        pendingSaves.removeValue(forKey: key)?.cancel()
        pendingWrites.removeValue(forKey: key)?()
    }

    private func scheduleSave(_ key: StoreKey, _ write: @escaping () -> Void) {
        guard saveDelay > .zero else { write(); return }
        pendingWrites[key] = write
        pendingSaves[key]?.cancel()
        pendingSaves[key] = Task { [weak self, saveDelay] in
            try? await Task.sleep(for: saveDelay)
            guard !Task.isCancelled, let self, let write = pendingWrites.removeValue(forKey: key) else { return }
            pendingSaves[key] = nil
            write()
        }
    }
}
