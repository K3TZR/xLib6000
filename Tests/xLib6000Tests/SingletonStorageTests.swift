import Foundation
import Testing
@testable import xLib6000

struct SingletonStorageTests {
    private final class Instance {
        let id: Int
        let onRelease: () -> Void

        init(id: Int = 0, onRelease: @escaping () -> Void = {}) {
            self.id = id
            self.onRelease = onRelease
        }

        deinit { onRelease() }
    }

    @Test func replacementIsVisibleDuringRelease() {
        let storage = SingletonStorage(Instance())
        let replacement = Instance()
        var released = false
        storage.instance = Instance { [weak storage] in
            released = true
            #expect(storage?.instance === replacement)
        }
        storage.instance = replacement
        #expect(released)
    }

    @Test func concurrentAccess() {
        let storage = SingletonStorage(Instance())
        DispatchQueue.concurrentPerform(iterations: 500) { index in
            storage.instance = Instance(id: index)
            let snapshot = storage.instance
            #expect((0..<500).contains(snapshot.id))
        }
        let final = Instance()
        storage.instance = final
        #expect(storage.instance === final)
    }
}
