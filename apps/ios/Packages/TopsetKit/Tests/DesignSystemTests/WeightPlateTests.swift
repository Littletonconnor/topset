import CoreGraphics
import Testing

@testable import DesignSystem

@MainActor
@Suite("A gym's plates")
struct WeightPlateTests {
    @Test("each plate is no larger than the next heavier one, in pounds and kilograms")
    func sizes() {
        let pounds = [45, 35, 25, 10, 5, 2.5].map { WeightPlate($0, metric: false).size }
        #expect(pounds == [0, 1, 2, 3, 4, 5])
        let kilograms = [25, 20, 15, 10, 5, 2.5, 1.25].map { WeightPlate($0, metric: true).size }
        #expect(kilograms == [0, 0, 1, 2, 3, 4, 5])
    }

    @Test("a 25 is green in pounds and red in kilograms")
    func colors() {
        #expect(WeightPlate(25, metric: false).color == .green)
        #expect(WeightPlate(25, metric: true).color == .red)
        #expect(WeightPlate(45, metric: false).color == .blue)
        #expect(WeightPlate(20, metric: true).color == .blue)
    }

    @Test("the heaviest go on first, and only what fits the sleeve is drawn")
    func fitting() {
        let mixed = [2.5, 45, 10].map { WeightPlate($0, metric: false) }
        #expect(WeightPlate.fitting(mixed).map(\.weight) == [45, 10, 2.5])
        let tooMany = Array(repeating: WeightPlate(45, metric: false), count: 14)
        #expect(WeightPlate.fitting(tooMany).count == 9)
    }

    @Test("there is a picture for every part of every size")
    func pictures() {
        for size in WeightPlate.sizes {
            for part in ["shade", "shine", "gold"] {
                #expect(LoadedBar.hasPicture("\(size.picture)-\(part)"), "\(size.picture)-\(part)")
            }
        }
    }
}
