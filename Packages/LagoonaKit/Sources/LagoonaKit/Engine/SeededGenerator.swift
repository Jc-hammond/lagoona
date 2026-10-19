/// A tiny, frozen pseudo-random generator (SplitMix64).
///
/// Puzzles — and especially daily puzzles — must come out identical on every device
/// and every OS version, so the engine never uses the system generator or the standard
/// library's `shuffled(using:)` / `random(in:using:)`, whose algorithms may change.
public struct SeededGenerator: RandomNumberGenerator, Sendable {
    private var state: UInt64

    public init(seed: UInt64) {
        state = seed
    }

    public mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }

    /// A value in `0..<bound`, using a fixed algorithm (multiply-shift).
    public mutating func next(below bound: Int) -> Int {
        precondition(bound > 0)
        return Int(((next() >> 32) &* UInt64(bound)) >> 32)
    }

    /// Fisher–Yates with this generator's frozen bounded values.
    public mutating func shuffle<T>(_ array: inout [T]) {
        guard array.count > 1 else { return }
        for i in stride(from: array.count - 1, to: 0, by: -1) {
            let j = next(below: i + 1)
            array.swapAt(i, j)
        }
    }
}
