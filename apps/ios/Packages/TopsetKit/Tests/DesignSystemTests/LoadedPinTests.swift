import CoreGraphics
import Testing

@testable import DesignSystem

@MainActor
@Suite("Plates on a pin")
struct LoadedPinTests {
    private let weights: [Double] = [45, 35, 25, 10, 5, 2.5]

    @Test("there is a picture for every plate, the bases and the pin")
    func pictures() {
        let plates = weights.map { PinPlate(WeightPlate($0, metric: false)) } + PinPlate.sets(["10"])
        for plate in plates {
            for part in ["shade", "shine", "gold"] {
                #expect(LoadedPin.hasPicture("\(plate.picture)-\(part)"), "\(plate.picture)-\(part)")
            }
        }
        #expect(
            PinPlate.sets(Array(repeating: "8", count: 9)).allSatisfy { LoadedPin.hasPicture("\($0.picture)-shade") })
        for name in ["pin-rod", "pin-scale", "pin-base"] { #expect(LoadedPin.hasPicture(name)) }
    }

    @Test("a plate for each set, never more than fit")
    func sets() {
        #expect(PinPlate.sets(["10", "9", "8"]).map(\.letters) == ["10", "9", "8"])
        #expect(PinPlate.sets([]).isEmpty)
        for count in 0...20 {
            let plates = PinPlate.sets((0..<count).map(String.init))
            let layout = PinLayout(size: CGSize(width: 190, height: 148), hasLabel: false)
            guard let last = plates.indices.last else { continue }
            let top = layout.point(layout.middle(of: last, plates) + plates[last].thickness / 2)
            #expect(top.y > 0, "\(count) sets")
        }
    }

    @Test("a heavy pile stays in the picture")
    func heavy() {
        let plates = PinLayout.fitting((0..<20).map { _ in PinPlate(WeightPlate(45, metric: false)) })
        let layout = PinLayout(size: CGSize(width: 190, height: 148), hasLabel: true)
        #expect(plates.count == 14, "630 lb of plates before the pile stops growing")
        let top = layout.point(layout.middle(of: 13, plates) + 19).y
        #expect(top - plates[13].radius * 0.174 * layout.scale > 0)
        #expect(layout.foot.y < 148)
    }
}
