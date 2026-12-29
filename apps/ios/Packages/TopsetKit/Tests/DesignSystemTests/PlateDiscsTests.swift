import Testing

@testable import DesignSystem

@MainActor
@Suite("Plate discs")
struct PlateDiscsTests {
    @Test("the same plate twice is one disc with a count, heaviest first")
    func counted() {
        let groups = PlateDiscs.counted([25, 45, 45, 2.5].map { WeightPlate($0, metric: false) })
        #expect(groups.map(\.plate.letters) == ["45", "25", "2.5"])
        #expect(groups.map(\.count) == [2, 1, 1])
    }
}
