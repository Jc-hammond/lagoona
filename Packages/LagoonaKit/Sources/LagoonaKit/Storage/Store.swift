import Foundation

/// Where things are saved. Keys are file-like names.
public enum StoreKey: Hashable, Sendable {
    case regularGame
    case dailyGames
    case releasedDailies
    case records
    case settings
    case supply

    var fileName: String {
        switch self {
        case .regularGame: "game-regular"
        case .dailyGames: "games-daily"
        case .releasedDailies: "dailies"
        case .records: "records"
        case .settings: "settings"
        case .supply: "supply"
        }
    }
}

/// Saves and loads Codable values. Implementations must be safe to call from the main actor.
public protocol Store: AnyObject, Sendable {
    func data(for key: StoreKey) -> Data?
    func setData(_ data: Data?, for key: StoreKey)
}

/// Each saved value is wrapped with a format version so later releases can migrate.
struct Envelope<Value: Codable>: Codable {
    var version: Int
    var value: Value
}

extension Store {
    public static var formatVersion: Int { 1 }

    public func load<Value: Codable>(_ type: Value.Type, for key: StoreKey) -> Value? {
        guard let data = data(for: key) else { return nil }
        return try? JSONDecoder().decode(Envelope<Value>.self, from: data).value
    }

    public func save<Value: Codable>(_ value: Value, for key: StoreKey) {
        let envelope = Envelope(version: Self.formatVersion, value: value)
        setData(try? JSONEncoder().encode(envelope), for: key)
    }

    public func remove(_ key: StoreKey) { setData(nil, for: key) }
}

/// In-memory store for tests. Still round-trips through JSON so Codable bugs show up.
public final class MemoryStore: Store, @unchecked Sendable {
    private let lock = NSLock()
    private var storage: [StoreKey: Data] = [:]

    public init() {}

    public func data(for key: StoreKey) -> Data? { lock.withLock { storage[key] } }

    public func setData(_ data: Data?, for key: StoreKey) { lock.withLock { storage[key] = data } }
}

/// JSON files in Application Support. Writes are atomic: a crash mid-write keeps the old file.
public final class FileStore: Store, @unchecked Sendable {
    private let directory: URL
    private let lock = NSLock()

    public init(directory: URL? = nil) {
        let base = directory ?? FileManager.default
            .urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appending(path: "Lagoona", directoryHint: .isDirectory)
        self.directory = base
        try? FileManager.default.createDirectory(at: base, withIntermediateDirectories: true)
    }

    private func url(_ key: StoreKey) -> URL {
        directory.appending(path: key.fileName + ".json")
    }

    public func data(for key: StoreKey) -> Data? {
        lock.withLock { try? Data(contentsOf: url(key)) }
    }

    public func setData(_ data: Data?, for key: StoreKey) {
        lock.withLock {
            if let data {
                try? data.write(to: url(key), options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
            } else {
                try? FileManager.default.removeItem(at: url(key))
            }
        }
    }
}
