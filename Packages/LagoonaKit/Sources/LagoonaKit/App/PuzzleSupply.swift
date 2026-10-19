import Foundation

/// Keeps a few ready puzzles per difficulty so starting a game never waits on generation.
@MainActor
final class PuzzleSupply {
    static let target = 2

    private var queues: [Difficulty: [Puzzle]]
    private let store: Store
    private let seed: @Sendable () -> UInt64
    private var refilling = false

    init(store: Store, seed: @escaping @Sendable () -> UInt64) {
        self.store = store
        self.seed = seed
        queues = store.load([Difficulty: [Puzzle]].self, for: .supply) ?? [:]
    }

    func readyCount(_ difficulty: Difficulty) -> Int { queues[difficulty]?.count ?? 0 }

    /// A ready puzzle if there is one, otherwise one generated on the spot.
    func take(_ difficulty: Difficulty) -> Puzzle {
        takeReady(difficulty) ?? PuzzleEngine.generate(difficulty, seed: seed())
    }

    /// A ready puzzle, or nil if the queue for `difficulty` is empty.
    func takeReady(_ difficulty: Difficulty) -> Puzzle? {
        guard var queue = queues[difficulty], !queue.isEmpty else { return nil }
        let puzzle = queue.removeFirst()
        queues[difficulty] = queue
        store.save(queues, for: .supply)
        return puzzle
    }

    /// A ready puzzle, or one generated off the main thread.
    func takeAsync(_ difficulty: Difficulty) async -> Puzzle {
        if let ready = takeReady(difficulty) { return ready }
        let s = seed()
        return await Task.detached(priority: .userInitiated) { PuzzleEngine.generate(difficulty, seed: s) }.value
    }

    /// Generates missing puzzles off the main thread, one at a time.
    func refill() async {
        guard !refilling else { return }
        refilling = true
        defer { refilling = false }
        for difficulty in Difficulty.allCases {
            while readyCount(difficulty) < Self.target {
                let s = seed()
                let puzzle = await Task.detached(priority: .utility) {
                    PuzzleEngine.generate(difficulty, seed: s)
                }.value
                queues[difficulty, default: []].append(puzzle)
                store.save(queues, for: .supply)
            }
        }
    }
}
