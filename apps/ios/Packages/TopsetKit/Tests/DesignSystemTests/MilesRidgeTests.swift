import SwiftUI
import Testing

@testable import DesignSystem

@MainActor
@Suite("Miles as a ridge")
struct MilesRidgeTests {
    @Test("each week stands as high as its share of the longest")
    func heights() {
        #expect(MilesRidge<EmptyView>.heights([5, 0, 10]) == [0.5, 0, 1])
        #expect(MilesRidge<EmptyView>.heights([0, 0]) == [0, 0])
    }
}
