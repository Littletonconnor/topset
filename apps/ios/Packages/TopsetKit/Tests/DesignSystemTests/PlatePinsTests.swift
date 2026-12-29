import CoreGraphics
import Testing

@testable import DesignSystem

@MainActor
@Suite("Loading pins on a page's ground")
struct PlatePinsTests {
    private func pins(_ count: Int, plates: Int, group: Int? = nil) -> [PlatePins.Pin] {
        (0..<count).map { .init(id: "\($0)", label: "\($0)", done: plates, spoken: "", startsGroup: $0 == group) }
    }

    @Test("gold is on top of the blue, never more than what is done, and white over both")
    func plates() {
        let pin = PlatePins.Pin(id: "a", label: "1", done: 3, best: 1, ahead: 1, spoken: "")
        #expect(pin.plates == [.done, .done, .best, .ahead])
        #expect(pin.landed == 3)
        #expect(PlatePins.Pin(id: "a", label: "1", done: 1, best: 4, ahead: -1, spoken: "").plates == [.best])
    }

    @Test(
        "every plate is on the page, clear of the next pin's and under the pin's top",
        arguments: [(1, 1), (2, 16), (6, 4), (12, 17), (26, 5), (6, 0)])
    func inside(count: Int, plates: Int) {
        let pins = pins(count, plates: plates, group: count > 4 ? 4 : nil)
        let height = PlatePinsShape.height(pins)
        let shape = PlatePinsShape(width: 393, height: height, pins: pins)
        var last: CGFloat = 0
        for pin in pins.indices {
            #expect(shape.post(pin).minY >= 0)
            for place in 0..<plates {
                let plate = shape.plate(pin, place)
                #expect(plate.minX >= last && plate.maxX <= 393 && plate.height >= 1)
                #expect(plate.minY > shape.post(pin).minY && plate.maxY <= height)
            }
            if plates > 0 { last = shape.plate(pin, 0).maxX }
        }
        #expect(height < 180)
    }

    @Test("a group stands apart from the one before")
    func groups() {
        let shape = PlatePinsShape(width: 393, height: 150, pins: pins(4, plates: 3, group: 2))
        #expect(shape.across(2) - shape.across(1) > shape.across(1) - shape.across(0))
    }

    @Test("a pin with room for more keeps one height as its plates land")
    func room() {
        let heights = [0, 3, 8].map { count in
            PlatePinsShape.height(
                [.init(id: "1", label: "1", done: count, spoken: "")], room: PlatePins.tall)
        }
        #expect(Set(heights).count == 1)
    }
}
