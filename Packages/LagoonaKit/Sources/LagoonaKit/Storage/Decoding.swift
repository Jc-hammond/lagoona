import Foundation

// Saved types decode field by field with a default for anything missing, so a field added
// in a later release (or dropped from one) never makes older saves unreadable. Unknown keys
// are ignored. A field that is present but malformed still fails, so the file is kept aside.

extension KeyedDecodingContainer {
    func decode<T: Decodable>(_ key: Key, default value: @autoclosure () -> T) throws -> T {
        try decodeIfPresent(T.self, forKey: key) ?? value()
    }
}
