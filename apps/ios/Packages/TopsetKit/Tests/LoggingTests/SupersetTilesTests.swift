import SwiftUI
import Testing

@testable import Logging

@MainActor
@Suite("Superset tiles")
struct SupersetTilesTests {
    @Test("up to three side by side, four in pairs, and one to a row at the largest text")
    func columns() {
        #expect([1, 2, 3, 4, 5].map { SupersetTiles<EmptyView>.columns($0, large: false) } == [1, 2, 3, 2, 2])
        #expect(SupersetTiles<EmptyView>.columns(3, large: true) == 1)
    }
}
