import Foundation

/// Maps calendar days to puzzles. The mapping is frozen: a released daily never changes.
public enum DailyChallenges {
    /// Bump only for dates after a change ships; released dailies are stored, never regenerated.
    static let generatorVersion = "v1"

    /// The first day with a daily challenge.
    public static let firstDay = DayKey(year: 2026, month: 10, day: 1)

    /// Mon–Tue Easy, Wed–Thu Medium, Fri–Sat Hard, Sun Expert.
    public static func difficulty(for day: DayKey) -> Difficulty {
        switch day.weekday {
        case 2, 3: .easy
        case 4, 5: .medium
        case 6, 7: .hard
        default: .expert
        }
    }

    /// Generates the daily for `day` from its date alone.
    public static func generate(for day: DayKey) -> Puzzle {
        PuzzleEngine.generate(difficulty(for: day), seed: seed(for: day))
    }

    static func seed(for day: DayKey) -> UInt64 {
        // FNV-1a over a fixed string: stable across devices, OS versions and Swift releases.
        var hash: UInt64 = 0xCBF2_9CE4_8422_2325
        for byte in "lagoona-daily-\(generatorVersion)-\(day.key)".utf8 {
            hash ^= UInt64(byte)
            hash &*= 0x0000_0100_0000_01B3
        }
        return hash
    }
}

/// A calendar day, independent of time zones once created.
public struct DayKey: Hashable, Codable, Comparable, Sendable, CustomStringConvertible {
    public let year: Int
    public let month: Int
    public let day: Int

    public init(year: Int, month: Int, day: Int) {
        self.year = year; self.month = month; self.day = day
    }

    /// The day `date` falls on in `calendar`'s time zone (the device's, in the app).
    public init(_ date: Date, calendar: Calendar = .current) {
        var local = Calendar(identifier: .gregorian)
        local.timeZone = calendar.timeZone
        let c = local.dateComponents([.year, .month, .day], from: date)
        self.init(year: c.year!, month: c.month!, day: c.day!)
    }

    public init?(key: String) {
        let parts = key.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3 else { return nil }
        guard (1...9999).contains(parts[0]), (1...12).contains(parts[1]), (1...31).contains(parts[2]) else { return nil }
        self.init(year: parts[0], month: parts[1], day: parts[2])
        guard self.key == key, day <= firstOfMonth.daysInMonth else { return nil }
    }

    public var key: String { String(format: "%04d-%02d-%02d", year, month, day) }
    public var description: String { key }

    public static func < (a: DayKey, b: DayKey) -> Bool { (a.year, a.month, a.day) < (b.year, b.month, b.day) }

    private static let gregorian: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }()

    public var date: Date {
        Self.gregorian.date(from: DateComponents(year: year, month: month, day: day))!
    }

    /// 1 = Sunday … 7 = Saturday.
    public var weekday: Int { Self.gregorian.component(.weekday, from: date) }

    public func adding(days: Int) -> DayKey {
        let d = Self.gregorian.date(byAdding: .day, value: days, to: date)!
        let c = Self.gregorian.dateComponents([.year, .month, .day], from: d)
        return DayKey(year: c.year!, month: c.month!, day: c.day!)
    }

    public var daysInMonth: Int { Self.gregorian.range(of: .day, in: .month, for: date)!.count }

    public var firstOfMonth: DayKey { DayKey(year: year, month: month, day: 1) }

    public func addingMonths(_ months: Int) -> DayKey {
        let d = Self.gregorian.date(byAdding: .month, value: months, to: firstOfMonth.date)!
        let c = Self.gregorian.dateComponents([.year, .month], from: d)
        return DayKey(year: c.year!, month: c.month!, day: 1)
    }
}

public enum DailyStatus: Equatable, Sendable {
    case solved, started, notPlayed, today, future, unavailable
}
