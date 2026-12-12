import Foundation
import Testing
import LagoonaKit

@Suite("Release measurements")
struct PerformanceTests {
    /// Fixed inputs make measurements comparable on the same machine.
    /// Report timings rather than gating on the speed of a hosted runner.
    @Test(.enabled(if: ProcessInfo.processInfo.environment["LAGOONA_BENCHMARK"] == "1"))
    func generationTimes() {
        let clock = ContinuousClock()
        for level in Difficulty.allCases {
            let times = (0..<10).map { seed -> Int in
                let start = clock.now
                let puzzle = PuzzleEngine.generate(level, seed: UInt64(seed))
                let span = (clock.now - start).components
                #expect(puzzle.difficulty == level)
                #expect(PuzzleEngine.solutionCount(puzzle.givens) == 1)
                return Int(span.seconds * 1_000_000 + span.attoseconds / 1_000_000_000_000)
            }.sorted()
            print("Generation \(level.name) · median \((times[4] + times[5]) / 2) µs · max \(times[9]) µs")
        }
    }
}
