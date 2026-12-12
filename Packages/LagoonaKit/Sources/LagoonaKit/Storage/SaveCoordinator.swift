import Foundation
import Observation

/// A finish is recoverable as soon as its journal entry is written. No later
/// board or history write may overtake an unfinished transaction.
@MainActor @Observable
final class SaveCoordinator {
    private struct Finish: Codable {
        let game: GameState
        let records: [GameRecord]
    }

    private let store: Store
    private let delay: Duration
    @ObservationIgnored private var timers: [StoreKey: Task<Void, Never>] = [:]
    @ObservationIgnored private var boards: [StoreKey: GameState] = [:]
    @ObservationIgnored private var finishes: [Finish] = []
    @ObservationIgnored private var pendingRecords: [GameRecord]?
    private(set) var needsRetry = false

    init(store: Store, delay: Duration) {
        self.store = store
        self.delay = delay
        if let staged = store.load(Finish.self, for: .pendingFinish) {
            finishes = [staged]
            flush()
        }
    }

    var records: [GameRecord] {
        pendingRecords ?? finishes.last?.records ?? store.load([GameRecord].self, for: .records) ?? []
    }

    func game(for key: StoreKey) -> GameState? {
        flush(key)
        return boards[key] ?? finishes.last { $0.game.saveKey == key }?.game
            ?? store.load(GameState.self, for: key)
    }

    func schedule(_ game: GameState) {
        let key = game.saveKey
        timers.removeValue(forKey: key)?.cancel()
        boards[key] = game
        guard delay > .zero else { flush(key); return }
        timers[key] = Task { [weak self, delay] in
            do { try await Task.sleep(for: delay) } catch { return }
            self?.flush(key)
        }
    }

    func finish(_ game: GameState, records: [GameRecord]) {
        timers.removeValue(forKey: game.saveKey)?.cancel()
        boards[game.saveKey] = nil
        pendingRecords = nil
        finishes.append(Finish(game: game, records: records))
        flush()
    }

    func saveRecords(_ records: [GameRecord]) {
        pendingRecords = records
        flush()
    }

    func flush(_ key: StoreKey? = nil) {
        while let finish = finishes.first {
            guard store.save(finish, for: .pendingFinish),
                  store.save(finish.game, for: finish.game.saveKey),
                  store.save(finish.records, for: .records),
                  store.remove(.pendingFinish) else {
                needsRetry = true
                return
            }
            finishes.removeFirst()
        }
        if let pendingRecords, store.save(pendingRecords, for: .records) { self.pendingRecords = nil }
        var failed = pendingRecords != nil
        for (slot, board) in boards where key == nil || key == slot || needsRetry {
            timers.removeValue(forKey: slot)?.cancel()
            if store.save(board, for: slot) { boards[slot] = nil } else { failed = true }
        }
        needsRetry = failed
    }
}

extension GameState {
    var saveKey: StoreKey {
        switch kind {
        case .regular: .regularGame
        case .daily(let key): .dailyGame(key)
        }
    }
}
