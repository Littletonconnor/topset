import CoreGraphics
import Testing

@testable import DesignSystem

@MainActor
@Suite("A bar from the front")
struct FrontBarTests {
    @Test("a full sleeve ends inside the bar, and a smaller bar keeps its shape")
    func frontBar() throws {
        let plates = WeightPlate.fitting(Array(repeating: WeightPlate(45, metric: false), count: 12))
        let full = FrontBar.frames(plates, in: CGSize(width: 220, height: 44))
        #expect(try #require(full.last).maxX < 110)
        #expect(FrontBar.fitting([WeightPlate(45, metric: false)], beyond: plates).isEmpty)
        let small = FrontBar.frames(plates, in: CGSize(width: 55, height: 11))
        #expect(abs(try #require(small.first).minX * 4 - full[0].minX) < 0.001)
    }
}
