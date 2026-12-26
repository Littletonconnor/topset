import CoreGraphics
import Testing

@testable import DesignSystem

@MainActor
@Suite("A muscle's sleeve")
struct SetSleeveTests {
    @Test("a muscle's plates fit their sleeve, as wide on every row", arguments: [1, 10, 16, 30])
    func sleeve(count: Int) throws {
        let size = CGSize(width: 173, height: 22)
        let plates = SetSleeve.plates(count, of: 30, in: size)
        #expect(plates.count == count)
        #expect(try #require(plates.last).maxX <= size.width)
        #expect(plates.first?.width == SetSleeve.plates(30, of: 30, in: size).first?.width)
        #expect(SetSleeve.plates(0, of: 16, in: size).isEmpty)
    }
}
