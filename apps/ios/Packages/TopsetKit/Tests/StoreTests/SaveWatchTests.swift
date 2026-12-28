import Foundation
import Testing

@testable import Store

@MainActor
@Suite("A save that fails")
struct SaveWatchTests {
    @Test("says so until a save goes through")
    func untilSaved() {
        let watch = SaveWatch()
        #expect(watch.save {} && !watch.isUnsaved)
        #expect(!watch.save { throw CocoaError(.fileWriteOutOfSpace) })
        #expect(watch.isUnsaved)
        #expect(!watch.save { throw CocoaError(.fileWriteOutOfSpace) })
        #expect(watch.isUnsaved)
        #expect(watch.save {})
        #expect(!watch.isUnsaved)
    }
}
