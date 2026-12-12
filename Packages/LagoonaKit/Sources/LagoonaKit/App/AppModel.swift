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
    public let record: GameRecord
    public let previousBest: TimeInterval?
    public let isReplay: Bool

    public var daily: DayKey? { record.daily }
    public var elapsed: TimeInterval { record.elapsed }
    public var mistakes: Int { record.mistakes }
    public var hintsUsed: Int { record.hintsUsed }
    public var isFlawless: Bool { record.isFlawless }
    public var isNewBest: Bool {
        !isReplay && record.eligibleForBest && (previousBest.map { elapsed < $0 } ?? true)
    }
    public var deltaVsBest: TimeInterval? {
        guard !isReplay, record.eligibleForBest else { return nil }
        return previousBest.map { elapsed - $0 }
    }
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

    private let archive: DailyLibrary
    private let saves: SaveCoordinator
    private var settingsUnsaved = false
    public var needsSaveRetry: Bool { saves.needsRetry || archive.needsRetry || settingsUnsaved }

    /// The day as of the last `refreshDay()`. Views showing `today` depend on it, so they
    /// re-render when the day rolls over instead of showing yesterday's daily.
    private var observedDay: DayKey
    @ObservationIgnored private let store: Store
    @ObservationIgnored private let clock: GameClock
    @ObservationIgnored private let calendar: Calendar
    @ObservationIgnored private let supply: PuzzleSupply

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
        let saves = SaveCoordinator(store: store, delay: saveDelay)
        self.saves = saves
        archive = DailyLibrary(store: store, saves: saves)
        observedDay = DayKey(clock.now, calendar: calendar)
        supply = PuzzleSupply(store: store, seed: seed)
        let savedSettings = store.load(AppSettings.self, for: .settings)
        settings = savedSettings ?? AppSettings()
        records = saves.records
        if let saved = saves.game(for: .regularGame) {
            regularGame = makeModel(saved)
        }
        if settings.installDay == nil {
            // An install that predates this (it has saved data but no day) keeps counting
            // from the first daily, as it always has.
            let isNew = savedSettings == nil && records.isEmpty && archive.started.isEmpty
            settings.installDay = isNew ? observedDay : DailyChallenges.firstDay
            settingsUnsaved = !store.save(settings, for: .settings)
        }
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
        saves.schedule(game.state)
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
        archive.puzzle(day)
    }

    public func prepareDaily(for day: DayKey) async {
        guard isDailyAvailable(day) else { return }
        await archive.prepare(day)
    }

    public func cachedDailyPuzzle(for day: DayKey) -> Puzzle? { archive.cached(day) }

    public func dailyPreviewValues(for day: DayKey) -> [Int]? {
        archive.preview(day, solved: isDailySolved(day))
    }

    public func isDailyAvailable(_ day: DayKey) -> Bool {
        day >= DailyChallenges.firstDay && day <= today
    }

    /// Opens (or resumes) the daily for `day`. Nil for days without a daily yet.
    @discardableResult
    public func openDaily(_ day: DayKey) -> GameModel? {
        guard isDailyAvailable(day) else { return nil }
        if let open = openDailyGame, open.state.kind == .daily(day.key) { return open }
        let state = archive.saved(day)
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
        if archive.started.contains(day.key) { return .started }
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
        settingsUnsaved = !store.save(settings, for: .settings)
    }

    // MARK: - Lifecycle

    public func setAppActive(_ active: Bool) {
        if active {
            refreshDay()
            if needsSaveRetry { flush() }
        }
        regularGame?.setAppActive(active)
        openDailyGame?.setAppActive(active)
        if !active { flush() }
    }

    /// Writes every pending save now.
    public func flush() {
        saves.flush()
        archive.retry()
        if settingsUnsaved { settingsUnsaved = !store.save(settings, for: .settings) }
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
            guard regularGame?.state.id == state.id else { return }
        case .daily(let key):
            archive.update(state, key: key)
        }
        // onFinish already saved the final state and its record together.
        if state.status != .won { saves.schedule(state) }
    }

    private func gameFinished(_ state: GameState) {
        guard state.status == .won else { return }
        if state.kind == .regular && regularGame?.state.id != state.id { return }
        let day = dailyDay(state)
        let replay = day.map(isDailySolved) ?? false
        let record = GameRecord(
            id: state.id, difficulty: state.puzzle.difficulty, daily: day, outcome: .solved,
            elapsed: currentElapsed(state), mistakes: state.mistakes,
            hintsUsed: GameState.hintsPerGame - state.hintsLeft, finishedAt: clock.now
        )
        lastResult = GameResult(
            puzzle: Puzzle(givens: state.puzzle.givens, solution: state.solution, difficulty: state.puzzle.difficulty),
            record: record, previousBest: stats(for: record.difficulty).best, isReplay: replay
        )
        if !replay && !records.contains(where: { $0.id == record.id }) { records.append(record) }
        saves.finish(state, records: records)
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
        saves.saveRecords(records)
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

}
