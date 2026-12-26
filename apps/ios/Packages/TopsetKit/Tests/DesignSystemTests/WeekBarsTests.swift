import CoreGraphics
import Testing

@testable import DesignSystem

@MainActor
@Suite("Weeks of cardio on the land")
struct WeekBarsTests {
    private func shape(_ amounts: [Double]) -> WeekBarsShape {
        WeekBarsShape(size: CGSize(width: 361, height: WeekBars.height), amounts: amounts)
    }

    @Test(
        "the runner and every amount stay in the picture",
        arguments: [[12, 11, 12, 12, 17, 21], [21, 20, 0, 12, 3, 2], [0, 0, 0, 0, 0, 0], [9000, 1]])
    func inside(amounts: [Double]) {
        let shape = shape(amounts)
        #expect(shape.runner.y >= 22 && shape.runner.y < 170)
        for week in amounts.indices { #expect(shape.label(week) > 0 && shape.label(week) < 170) }
    }

    @Test("an amount moves over a bar too short to hold it")
    func short() {
        let shape = shape([20, 2])
        #expect(shape.holdsLabel(0) && !shape.holdsLabel(1))
        #expect(shape.label(1) < shape.bar(1).minY)
        #expect(shape.runner.y < shape.label(1))
    }
}
