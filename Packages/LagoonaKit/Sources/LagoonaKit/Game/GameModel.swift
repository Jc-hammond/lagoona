import Foundation
import Observation

/// One game session. Views send intents and read state; `lastFeedback` says what just
/// happened so the view layer can animate and give haptics.
@MainActor
@Observable
public final class GameModel {
    public enum Direction: Sendable { case up, down, left, right }

    public enum Highlight: Equatable, Sendable { case none, peer, sameDigit }

    public struct CellState: Equatable, Sendable {
        public let index: Int
        public let value: Int
        public let isGiven: Bool
        public let notes: [Int]
        public let isWrongVisible: Bool
        public let isSelected: Bool
        public let highlight: Highlight
    }

    public private(set) var state: GameState
    public var options: GameOptions
    /// Events from the most recent intent.
    public private(set) var lastFeedback: [Feedback] = []
    /// Increments with every intent that produced feedback, so views can react to repeats.
    public private(set) var feedbackSequence = 0

    /// Called after every change, for autosave.
    @ObservationIgnored public var onChange: ((GameState) -> Void)?
    /// Called once when the game is won or lost.
    @ObservationIgnored public var onFinish: ((GameState) -> Void)?
    /// Called with the old state just before a restart wipes it.
    @ObservationIgnored public var onWillRestart: ((GameState) -> Void)?
    /// Called with (cell, digit) when a placement switched the game to a second valid
    /// solution. Generated puzzles are proven unique, so this is a bug worth recording.
    @ObservationIgnored public var onAlternateSolution: ((Int, Int) -> Void)?

    @ObservationIgnored private let clock: GameClock
    private var runningSince: Date?
    private var appActive = true
    private var sheetPresented = false
    private var onScreen = true

    public init(state: GameState, options: GameOptions, clock: GameClock) {
        self.state = state
        self.options = options
        self.clock = clock
        syncTimer()
    }

    // MARK: - Reading

    public var puzzle: Puzzle { state.puzzle }
    public var difficulty: Difficulty { state.puzzle.difficulty }
    public var status: GameState.Status { state.status }
    public var selected: Int { state.selected }
    public var isNotesMode: Bool { state.notesMode }
    public var mistakes: Int { state.mistakes }
    public var hintsLeft: Int { state.hintsLeft }
    public var usedHint: Bool { state.usedHint }
    public var isMistakeLimitActive: Bool { options.isMistakeLimitActive }
    public var canUseSecondChance: Bool { state.status == .lost && !state.secondChanceUsed }
    public var canFillAllNotes: Bool { difficulty.allowsFillAllNotes }
    public var canUndo: Bool { isPlayable && !state.history.isEmpty }
    public var canErase: Bool { canEdit(state.selected) && (state.values[state.selected] != 0 || state.notes[state.selected] != 0) }
    public var canHint: Bool { isPlayable && state.hintsLeft > 0 }
    /// True while the elapsed timer is actively advancing.
    public var isTimerRunning: Bool { runningSince != nil }

    public var elapsed: TimeInterval {
        state.elapsed + (runningSince.map { clock.now.timeIntervalSince($0) } ?? 0)
    }

    private var isBoardFull: Bool { !state.values.contains(0) }

    private func isGiven(_ i: Int) -> Bool { state.puzzle.givens[i] != 0 }
    private func isCorrect(_ i: Int) -> Bool { state.values[i] == state.solution[i] }

    /// If `digit` at `i` doesn't match the current solution but still leads to a valid
    /// finished grid (keeping the givens and every correct number), switch to that grid.
    private func adoptAlternateSolution(placing digit: Int, at i: Int) {
        guard digit != state.solution[i] else { return }
        var board = Board()
        for j in 0..<81 where j != i && (isGiven(j) || isCorrect(j)) { board[j] = state.values[j] }
        board[i] = digit
        if let other = PuzzleEngine.solve(board) {
            state.chosenSolution = other
            onAlternateSolution?(i, digit)
        }
    }
    private func isWrong(_ i: Int) -> Bool { state.values[i] != 0 && !isCorrect(i) }

    public func cell(_ i: Int) -> CellState {
        let value = state.values[i]
        let sel = state.selected
        let selectedValue = state.values[sel]
        var highlight = Highlight.none
        if i != sel {
            let sameUnit = Geometry.sees[sel * 81 + i]
            if options.highlightMatching, value != 0, value == selectedValue, !options.checksImmediately || !isWrong(i) {
                highlight = .sameDigit
            } else if options.highlightPeers, sameUnit {
                highlight = .peer
            }
        }
        return CellState(
            index: i,
            value: value,
            isGiven: isGiven(i),
            notes: Mask.digits(state.notes[i]),
            isWrongVisible: isWrong(i) && (options.checksImmediately || isBoardFull),
            isSelected: i == sel,
            highlight: highlight
        )
    }

    /// Delayed checking counts all entries so the keypad never grades a guess.
    public func remaining(_ digit: Int) -> Int {
        remainingCounts()[digit]
    }

    /// Remaining count for every digit in one pass; index 0 is unused.
    public func remainingCounts() -> [Int] {
        var counts = Array(repeating: 9, count: 10)
        for i in 0..<81 where state.values[i] != 0 && (!options.checksImmediately || isCorrect(i)) {
            let digit = state.values[i]
            counts[digit] = max(0, counts[digit] - 1)
        }
        return counts
    }

    /// In delayed mode, progress measures filled cells regardless of correctness.
    public var progress: Double {
        let open = (0..<81).filter { !isGiven($0) }
        guard !open.isEmpty else { return 1 }
        let filled = open.filter { options.checksImmediately ? isCorrect($0) : state.values[$0] != 0 }
        return Double(filled.count) / Double(open.count)
    }

    // MARK: - Intents

    public func select(_ i: Int) {
        guard isPlayable, (0..<81).contains(i) else { return }
        state.selected = i
        var ripple: [Int: Int] = [:]
        if options.highlightPeers {
            for p in Geometry.peers[i] { ripple[p] = distance(i, p) }
        }
        emit([.selected(cell: i, ripple: ripple)])
    }

    public func moveSelection(_ direction: Direction) {
        guard isPlayable else { return }
        let r = Geometry.row(state.selected), c = Geometry.column(state.selected)
        switch direction {
        case .up: select(max(0, r - 1) * 9 + c)
        case .down: select(min(8, r + 1) * 9 + c)
        case .left: select(r * 9 + max(0, c - 1))
        case .right: select(r * 9 + min(8, c + 1))
        }
    }

    public func toggleNotesMode() {
        guard isPlayable else { return }
        state.notesMode.toggle()
        changed()
    }

    /// Places `digit` in the selected cell, or pencils it in when Notes is on.
    public func place(_ digit: Int) {
        guard (1...9).contains(digit) else { return }
        if state.notesMode { toggleNote(digit); return }
        let i = state.selected
        guard canEdit(i), state.values[i] != digit else { return }
        let events = recordingHistory(cell: i) { () -> [Feedback] in
            adoptAlternateSolution(placing: digit, at: i)
            state.values[i] = digit
            state.notes[i] = 0

            if !options.checksImmediately {
                return [.placed(cell: i)] + afterPlacement(i)
            }
            guard isCorrect(i) else {
                var events: [Feedback] = []
                state.mistakes += 1
                events.append(.mistake(cell: i))
                if options.isMistakeLimitActive, state.mistakes >= GameState.mistakeLimit {
                    finish(.lost)
                    events.append(.lost)
                }
                return events
            }
            return [.placed(cell: i)] + afterPlacement(i)
        }
        emit(events)
    }

    /// Toggles a pencil mark in the selected cell regardless of Notes mode.
    public func toggleNote(_ digit: Int) {
        let i = state.selected
        guard canEdit(i), state.values[i] == 0, (1...9).contains(digit) else { return }
        let isOn = recordingHistory(cell: i) { () -> Bool in
            state.notes[i] ^= Mask.bit(digit)
            return state.notes[i] & Mask.bit(digit) != 0
        }
        emit([.noteToggled(cell: i, digit: digit, isOn: isOn)])
    }

    public func erase() {
        let i = state.selected
        guard canEdit(i), state.values[i] != 0 || state.notes[i] != 0 else { return }
        recordingHistory(cell: i) {
            state.values[i] = 0
            state.notes[i] = 0
        }
        emit([.removed(cell: i)])
    }

    public func undo() {
        guard isPlayable, let last = state.history.popLast() else { return }
        if let changes = last.changes {
            for change in changes {
                state.values[change.index] = change.value
                state.notes[change.index] = change.notes
            }
        } else if let values = last.values, let notes = last.notes {
            state.values = values
            state.notes = notes
        }
        state.selected = last.cell
        emit([.undone(cell: last.cell)])
    }

    public func hint() {
        guard isPlayable, state.hintsLeft > 0 else { return }
        let sel = state.selected
        let target: Int?
        if !options.checksImmediately && !isBoardFull {
            target = state.values[sel] == 0 ? sel : state.values.firstIndex(of: 0)
        } else {
            target = (!isGiven(sel) && !isCorrect(sel)) ? sel : (0..<81).first { !isGiven($0) && !isCorrect($0) }
        }
        guard let i = target else { return }
        let events = recordingHistory(cell: i) { () -> [Feedback] in
            state.values[i] = state.solution[i]
            state.notes[i] = 0
            state.hintsLeft -= 1
            state.usedHint = true
            state.selected = i
            return [.hint(cell: i)] + afterPlacement(i)
        }
        emit(events)
    }

    public func fillAllNotes() {
        guard isPlayable, canFillAllNotes else { return }
        recordingHistory(cell: state.selected) {
            let candidates = PuzzleEngine.candidates(Board(cells: state.values))
            for i in 0..<81 {
                state.notes[i] = state.values[i] == 0
                    ? candidates[i].reduce(UInt16(0)) { $0 | Mask.bit($1) }
                    : 0
            }
        }
        emit([.notesFilled])
    }

    public func useSecondChance() {
        guard canUseSecondChance else { return }
        state.secondChanceUsed = true
        state.mistakes = GameState.mistakeLimit - 1
        state.status = .playing
        syncTimer()
        changed()
    }

    /// Same puzzle, everything else from scratch.
    public func restart() {
        onWillRestart?(state)
        let fresh = GameState(puzzle: state.puzzle, kind: state.kind)
        state = fresh
        runningSince = nil
        syncTimer()
        changed()
    }

    public func pause() {
        guard state.status == .playing else { return }
        state.status = .paused
        syncTimer()
        emit([.paused])
    }

    public func resume() {
        guard state.status == .paused else { return }
        state.status = .playing
        syncTimer()
        emit([.resumed])
    }

    public func setAppActive(_ active: Bool) {
        appActive = active
        syncTimer()
        if !active { changed() }
    }

    /// Whether the game screen is showing. The clock only runs while it is.
    public func setOnScreen(_ visible: Bool) {
        onScreen = visible
        syncTimer()
        if !visible { changed() }
    }

    public func setSheetPresented(_ presented: Bool) {
        sheetPresented = presented
        syncTimer()
    }

    public func update(options newOptions: GameOptions) {
        options = newOptions
        changed()
    }

    #if DEBUG
    /// Debug builds only: fills every cell but the last `remaining` with the solution.
    public func debugFill(leaving remaining: Int) {
        let open = (0..<81).filter { !isGiven($0) && !isCorrect($0) }
        for i in open.dropLast(remaining) { state.values[i] = state.solution[i] }
        if let last = open.suffix(remaining).first { state.selected = last }
        changed()
    }
    #endif

    // MARK: - Rules

    private var isPlayable: Bool { state.status == .playing }

    private func canEdit(_ i: Int) -> Bool {
        isPlayable && !isGiven(i) && (!options.checksImmediately || !isCorrect(i))
    }

    private func distance(_ a: Int, _ b: Int) -> Int {
        abs(Geometry.row(a) - Geometry.row(b)) + abs(Geometry.column(a) - Geometry.column(b))
    }

    private func recordingHistory<Result>(cell: Int, _ body: () -> Result) -> Result {
        let beforeValues = state.values
        let beforeNotes = state.notes
        let result = body()
        // A won game drops its undo history; don't re-append the winning move.
        guard state.status != .won else { return result }
        var deltas: [GameState.CellDelta] = []
        for idx in 0..<81 where state.values[idx] != beforeValues[idx] || state.notes[idx] != beforeNotes[idx] {
            deltas.append(.init(index: idx, value: beforeValues[idx], notes: beforeNotes[idx]))
        }
        state.history.append(.init(changes: deltas, cell: cell))
        return result
    }

    private func afterPlacement(_ i: Int) -> [Feedback] {
        var events: [Feedback] = []
        let digit = state.values[i]
        if options.autoRemoveNotes {
            let cleared = Geometry.peers[i].filter { state.notes[$0] & Mask.bit(digit) != 0 }.sorted()
            for c in cleared { state.notes[c] &= ~Mask.bit(digit) }
            if !cleared.isEmpty { events.append(.notesCleared(cells: cleared)) }
        }
        // Note cleanup follows the entered digit, equally for right and wrong entries.
        // Unit celebrations and completion haptics would give the answer away.
        if !options.checksImmediately && !isBoardFull { return events }
        if !options.checksImmediately && !(0..<81).allSatisfy(isCorrect) {
            return events + revealIfFull()
        }
        let units = Geometry.units.filter { $0.contains(i) && $0.allSatisfy(isCorrect) }
        if !units.isEmpty {
            var stagger: [Int: Int] = [:]
            for unit in units { for c in unit { stagger[c] = distance(i, c) } }
            events.append(.unitsCompleted(stagger: stagger, count: units.count))
        }
        if remaining(digit) == 0 { events.append(.digitUsedUp(digit)) }
        if (0..<81).allSatisfy(isCorrect) {
            finish(.won)
            events.append(.solved)
        } else {
            events += revealIfFull()
        }
        return events
    }

    private func revealIfFull() -> [Feedback] {
        guard !options.checksImmediately, isBoardFull else { return [] }
        let wrong = (0..<81).filter(isWrong)
        return wrong.isEmpty ? [] : [.mistakesRevealed(cells: wrong)]
    }

    private func finish(_ status: GameState.Status) {
        state.status = status
        // A won game can't be undone, so its history is dead weight in every save.
        if status == .won { state.history = [] }
        syncTimer()
        onFinish?(state)
    }

    // MARK: - Timer

    private var shouldRun: Bool { state.status == .playing && appActive && onScreen && !sheetPresented }

    private func syncTimer() {
        if shouldRun, runningSince == nil {
            runningSince = clock.now
        } else if !shouldRun, let since = runningSince {
            state.elapsed += clock.now.timeIntervalSince(since)
            runningSince = nil
        }
    }

    // MARK: - Output

    private func emit(_ events: [Feedback]) {
        lastFeedback = events
        feedbackSequence += 1
        changed()
    }

    private func changed() {
        var snapshot = state
        snapshot.elapsed = elapsed
        onChange?(snapshot)
    }
}
