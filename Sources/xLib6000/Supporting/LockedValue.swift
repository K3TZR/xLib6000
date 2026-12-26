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
        set {
            // A deinitializer can reenter this storage or acquire another lock.
            // Retain the old value until the assignment and unlock are complete.
            var previous = newValue
            lock.withLock { swap(&value, &previous) }
            withExtendedLifetime(previous) {}
        }

        // Keep a subscript assignment or mutating method under one lock.
        // The yielded value is exclusively borrowed. Do not reenter this
        // property from a callback during an in-place mutation.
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

// All accesses to value are locked, including the full duration of _modify.
// Copies returned to callers must themselves be safe to share.
extension LockedValue: @unchecked Sendable where Value: Sendable {}

/// Synchronous storage for a replaceable singleton. Only the reference slot is
/// shared here. Its owner remains responsible for synchronizing instance state.
/// Keep this internal so arbitrary LockedValue payloads do not become Sendable.
final class SingletonStorage<Instance: AnyObject>: @unchecked Sendable {
    private let slot: LockedValue<Instance>

    init(_ instance: Instance) {
        slot = LockedValue(wrappedValue: instance)
    }

    var instance: Instance {
        get { slot.wrappedValue }
        set { slot.wrappedValue = newValue }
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
