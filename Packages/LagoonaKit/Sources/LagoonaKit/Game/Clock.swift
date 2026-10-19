import Foundation

/// The game's only source of time, so tests can control it.
public protocol GameClock: AnyObject, Sendable {
    var now: Date { get }
}

public final class SystemClock: GameClock {
    public init() {}
    public var now: Date { Date() }
}

/// A clock that only moves when told to.
public final class TestClock: GameClock, @unchecked Sendable {
    private let lock = NSLock()
    private var current: Date

    public init(_ start: Date = Date(timeIntervalSince1970: 1_792_000_000)) {
        current = start
    }

    public var now: Date { lock.withLock { current } }

    public func advance(_ seconds: TimeInterval) {
        lock.withLock { current += seconds }
    }

    public func set(_ date: Date) {
        lock.withLock { current = date }
    }
}
