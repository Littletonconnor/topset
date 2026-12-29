import SwiftUI
import Testing

@testable import DesignSystem

@Suite("A tape measure")
struct TapeMeasureShapeTests {
    private func shape(_ reading: TapeMeasure.Reading) -> TapeMeasureShape {
        TapeMeasureShape(size: CGSize(width: 393, height: TapeMeasureShape.height), reading: reading)
    }

    @Test("numbers stand on whole inches, and the pointer on the reading")
    func inches() {
        let shape = shape(.init(now: 33.5, from: 34))
        #expect(shape.across(33.5) == shape.pointer)
        #expect(shape.ticks.compactMap(\.value).contains(33))
        #expect(shape.across(34) < shape.mouth)
    }

    @Test("a big change shrinks the tape, so where it was still shows", arguments: [4.0, 30])
    func big(change: Double) {
        let shape = shape(.init(now: 40, from: 40 + change))
        #expect(shape.across(40 + change) <= shape.mouth)
        let numbers = shape.ticks.filter { $0.value != nil }.map(\.x)
        #expect(zip(numbers, numbers.dropFirst()).allSatisfy { $1 - $0 >= 40 })
    }

    @Test("centimetres are marked in halves")
    func metric() {
        let shape = shape(.init(now: 85, isMetric: true))
        #expect(shape.ticks.map(\.length).filter { $0 == 9 }.isEmpty)
    }
}
