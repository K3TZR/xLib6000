import Foundation

/// Protect a single value, including collections of non-Sendable model references.
/// The lock protects membership, not the objects stored in the collection.
@propertyWrapper
public final class LockedValue<Value> {
    private let lock = NSRecursiveLock()
    private var value: Value

    public init(wrappedValue: Value) {
        value = wrappedValue
    }

    public var wrappedValue: Value {
        get { lock.withLock { value } }
        set { lock.withLock { value = newValue } }

        // Keep a subscript assignment or mutating method under one lock.
        _modify {
            lock.lock()
            defer { lock.unlock() }
            yield &value
        }
    }

    /// Keep callbacks and notifications outside this critical section.
    func modify<Result>(_ body: (inout Value) -> Result) -> Result {
        lock.withLock { body(&value) }
    }
}

extension Dictionary where Value: AnyObject {
    /// Resolve competing insertions in one mutation. Construct the candidate
    /// before taking the collection lock and parse status after releasing it.
    mutating func insertIfAbsent(_ candidate: Value, forKey key: Key) -> Value {
        if let existing = self[key] { return existing }
        self[key] = candidate
        return candidate
    }

    /// A removal observer may have already replaced the model at this key.
    @discardableResult
    mutating func remove(_ model: Value, forKey key: Key) -> Bool {
        guard self[key] === model else { return false }
        removeValue(forKey: key)
        return true
    }
}
