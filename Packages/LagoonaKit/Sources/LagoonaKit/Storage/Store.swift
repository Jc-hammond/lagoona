import Foundation
import os

/// Where things are saved. Keys are file-like names.
public indirect enum StoreKey: Hashable, Sendable {
    case pendingFinish
    case regularGame
    /// 1.0 only: every daily game in one dictionary. Read once to migrate, then removed.
    case dailyGames
    /// One daily game, by day key (`yyyy-MM-dd`).
    case dailyGame(String)
    /// Day keys of dailies that are started but not solved, so launch needn't read every game.
    case startedDailies
    case releasedDailies
    case records
    case settings
    case supply
    /// Diagnostics: recent placements that fit a second solution. Never leaves the device.
    case alternateSolutions
    /// A saved file that would not decode, kept aside so the next save can't destroy it.
    case unreadable(StoreKey)

    var fileName: String {
        switch self {
        case .pendingFinish: "pending-finish"
        case .regularGame: "game-regular"
        case .dailyGames: "games-daily"
        case let .dailyGame(day): "game-daily-" + day
        case .startedDailies: "dailies-started"
        case .releasedDailies: "dailies"
        case .records: "records"
        case .settings: "settings"
        case .supply: "supply"
        case .alternateSolutions: "alternate-solutions"
        case let .unreadable(key): key.fileName + ".unreadable"
        }
    }
}

/// What `loadResult` found under a key.
public enum StoreLoad<Value> {
    /// Nothing saved.
    case missing
    /// Decoded. `version` is the format version the value was saved with.
    case loaded(Value, version: Int)
    /// Something is saved but it would not decode. It has been kept under `.unreadable(key)`.
    case unreadable
}

/// Saves and loads Codable values. Implementations must be safe to call from the main actor.
public protocol Store: AnyObject, Sendable {
    func data(for key: StoreKey) -> Data?
    @discardableResult func setData(_ data: Data?, for key: StoreKey) -> Bool
}

/// Each saved value is wrapped with a format version so later releases can migrate.
struct Envelope<Value: Codable>: Codable {
    var version: Int
    var value: Value
}

/// Just the version, read before the value so a later release can migrate older formats.
private struct EnvelopeVersion: Decodable {
    var version: Int
}

private let storeLog = Logger(subsystem: "com.connorHammond.Sudoku", category: "store")

extension Store {
    public static var formatVersion: Int { 1 }

    /// Loads `key`, telling "nothing saved" apart from "saved but unreadable". Unreadable data
    /// is copied to `.unreadable(key)` (the first copy is never overwritten) before returning.
    public func loadResult<Value: Codable>(_ type: Value.Type, for key: StoreKey) -> StoreLoad<Value> {
        guard let data = data(for: key) else { return .missing }
        do {
            let version = try JSONDecoder().decode(EnvelopeVersion.self, from: data).version
            // Migration hook: when `formatVersion` changes, convert data saved with an older
            // `version` here before decoding it. Version 1 is the only format so far.
            let value = try JSONDecoder().decode(Envelope<Value>.self, from: data).value
            return .loaded(value, version: version)
        } catch {
            storeLog.error("\(key.fileName, privacy: .public) would not decode; keeping it aside: \(error, privacy: .public)")
            if self.data(for: .unreadable(key)) == nil { setData(data, for: .unreadable(key)) }
            return .unreadable
        }
    }

    /// The saved value, or nil if there is none or it would not decode (see `loadResult`).
    public func load<Value: Codable>(_ type: Value.Type, for key: StoreKey) -> Value? {
        if case let .loaded(value, _) = loadResult(type, for: key) { return value }
        return nil
    }

    @discardableResult public func save<Value: Codable>(_ value: Value, for key: StoreKey) -> Bool {
        let envelope = Envelope(version: Self.formatVersion, value: value)
        do {
            return setData(try JSONEncoder().encode(envelope), for: key)
        } catch {
            storeLog.error("Encoding failed for \(key.fileName): \(error.localizedDescription)")
            return false
        }
    }

    @discardableResult public func remove(_ key: StoreKey) -> Bool { setData(nil, for: key) }
}

/// In-memory store for tests. Still round-trips through JSON so Codable bugs show up.
public final class MemoryStore: Store, @unchecked Sendable {
    private let lock = NSLock()
    private var storage: [StoreKey: Data] = [:]

    public init() {}

    public func data(for key: StoreKey) -> Data? { lock.withLock { storage[key] } }

    @discardableResult public func setData(_ data: Data?, for key: StoreKey) -> Bool {
        lock.withLock { storage[key] = data }
        return true
    }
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

    @discardableResult public func setData(_ data: Data?, for key: StoreKey) -> Bool {
        lock.withLock {
            do {
                if let data {
                    try data.write(to: url(key), options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
                } else {
                    try FileManager.default.removeItem(at: url(key))
                }
                return true
            } catch let error as CocoaError where data == nil && error.code == .fileNoSuchFile {
                return true
            } catch {
                storeLog.error("Save failed for \(key.fileName): \(error.localizedDescription)")
                return false
            }
        }
    }
}
