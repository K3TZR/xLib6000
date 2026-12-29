import Foundation
import Synchronization

/// Per-instance storage for synchronous, KVO-observable models.
/// Owners must disable automatic KVO for properties changed through update.
final class ModelStorage<State: Sendable>: Sendable {
    private let state: Mutex<State>
    private let writer = NSRecursiveLock()

    /// Serialize a calculation that reads related properties before calling update.
    func withWriter<Result>(_ body: () -> Result) -> Result {
        writer.withLock(body)
    }

    /// Claim the first complete status update before posting the model's added notification.
    func markInitialized(_ flag: WritableKeyPath<State, Bool>, when ready: (State) -> Bool = { _ in true }) -> Bool {
        modify { values in
            guard !values[keyPath: flag], ready(values) else { return false }
            values[keyPath: flag] = true
            return true
        }
    }

    init(_ initial: State) {
        state = Mutex(initial)
    }

    subscript<Value: Sendable>(_ field: KeyPath<State, Value>) -> Value {
        state.withLock { $0[keyPath: field] }
    }

    /// Atomically update private bookkeeping. Never call observers or reenter storage here.
    func modify<Result: Sendable>(_ body: (inout State) -> Result) -> Result {
        writer.withLock {
            state.withLock { body(&$0) }
        }
    }

    /// Serialize each notification pair while allowing observers to read and reenter on this thread.
    /// The mutex is released before KVO or the optional command callback runs.
    func update<Owner: NSObject, Value: Equatable & Sendable>(
        _ owner: Owner,
        _ field: WritableKeyPath<State, Value>,
        _ property: KeyPath<Owner, Value>,
        _ value: Value,
        onChange: () -> Void = {}
    ) {
        writer.withLock {
            guard self[field] != value else { return }
            owner.willChangeValue(for: property)
            state.withLock { $0[keyPath: field] = value }
            // Preserve command order if a didChange observer makes another edit.
            onChange()
            owner.didChangeValue(for: property)
        }
    }
}
