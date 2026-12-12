import Foundation
import Observation

/// The archive owns puzzle identity, previews, migration and the started-day index.
@MainActor @Observable
final class DailyLibrary {
    private let store: Store
    private let saves: SaveCoordinator
    private(set) var started: Set<String>
    private var puzzles: [String: Puzzle]
    private var previews: [String: [Int]] = [:]
    private var legacy: [String: GameState] = [:]
    @ObservationIgnored private var loading: [DayKey: Task<Puzzle, Never>] = [:]
    private(set) var needsRetry = false

    init(store: Store, saves: SaveCoordinator) {
        self.store = store
        self.saves = saves
        started = Set(store.load([String].self, for: .startedDailies) ?? [])
        puzzles = store.load([String: Puzzle].self, for: .releasedDailies) ?? [:]
        migrate()
    }

    private static func isStarted(_ state: GameState) -> Bool {
        state.status != .won && (!state.history.isEmpty || state.mistakes > 0)
    }

    /// On retry, individual saves may already include more recent moves.
    private func migrate() {
        guard let old = store.load([String: GameState].self, for: .dailyGames) else { return }
        legacy = old
        var complete = true
        for (key, var state) in old {
            guard DayKey(key: key) != nil, state.kind == .daily(key) else { complete = false; continue }
            if let newer = saves.game(for: .dailyGame(key)) {
                state = newer
            } else {
                if state.status == .won { state.history = [] }
                if !store.save(state, for: .dailyGame(key)) ||
                    store.load(GameState.self, for: .dailyGame(key)) != state { complete = false }
            }
            if Self.isStarted(state) { started.insert(key) } else { started.remove(key) }
        }
        let index = started.sorted()
        guard complete, store.save(index, for: .startedDailies),
              store.load([String].self, for: .startedDailies) == index,
              store.remove(.dailyGames) else { needsRetry = true; return }
        legacy = [:]
    }

    func retry() {
        guard needsRetry else { return }
        needsRetry = !store.save(started.sorted(), for: .startedDailies) ||
            !store.save(puzzles, for: .releasedDailies)
        if store.data(for: .dailyGames) != nil { migrate() }
    }

    func saved(_ day: DayKey) -> GameState? {
        saves.game(for: .dailyGame(day.key)) ?? legacy[day.key]
    }

    func update(_ state: GameState, key: String) {
        previews[key] = state.values
        let active = Self.isStarted(state)
        guard started.contains(key) != active else { return }
        if active { started.insert(key) } else { started.remove(key) }
        if !store.save(started.sorted(), for: .startedDailies) { needsRetry = true }
    }

    func preview(_ day: DayKey, solved: Bool) -> [Int]? {
        if solved { return puzzles[day.key]?.solution.cells }
        return previews[day.key] ?? puzzles[day.key]?.givens.cells
    }

    func cached(_ day: DayKey) -> Puzzle? { puzzles[day.key] }

    func puzzle(_ day: DayKey) -> Puzzle {
        if let puzzle = cached(day) { return puzzle }
        return cache(DailyChallenges.generate(for: day), day: day)
    }

    func prepare(_ day: DayKey) async {
        if started.contains(day.key), previews[day.key] == nil, let state = saved(day) {
            previews[day.key] = state.values
            _ = cache(state.puzzle, day: day)
        }
        guard cached(day) == nil else { return }
        let task = loading[day] ?? Task.detached(priority: .userInitiated) {
            DailyChallenges.generate(for: day)
        }
        loading[day] = task
        let generated = await task.value
        loading[day] = nil
        _ = cache(generated, day: day)
    }

    private func cache(_ puzzle: Puzzle, day: DayKey) -> Puzzle {
        if let existing = cached(day) { return existing }
        puzzles[day.key] = puzzle
        if !store.save(puzzles, for: .releasedDailies) { needsRetry = true }
        return puzzle
    }
}
