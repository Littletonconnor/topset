import CoreGraphics
import Testing

@testable import DesignSystem

@MainActor
@Suite("Weeks as a ridge")
struct ClimbShapeTests {
    private func shape(_ weeks: Int) -> ClimbShape {
        ClimbShape(
            size: CGSize(width: 370, height: 210), weeks: (0..<weeks).map { Double($0 % 5) / 4 })
    }

    @Test("every week is inside the picture, clear of the title and the numbers", arguments: [1, 4, 8, 12, 16])
    func inside(weeks: Int) {
        let shape = shape(weeks)
        for week in 0..<weeks {
            let point = shape.point(Double(week))
            #expect(point.x > 0 && point.x < 370)
            #expect(point.y >= 210 * 0.45 && point.y <= 210 - 40)
        }
        #expect(shape.across(shape.ends.lowerBound) <= 0)
        #expect(weeks == 1 || shape.across(shape.ends.upperBound) >= 370)
    }

    @Test("the ridge stays between the two weeks either side of it")
    func between() {
        let shape = ClimbShape(size: CGSize(width: 370, height: 210), weeks: [0.3, 0.9, 1, 0.2, 0.2, 0.6])
        for step in 0..<50 {
            let week = Double(step) / 10
            let ends = [shape.height(week.rounded(.down)), shape.height(week.rounded(.down) + 1)].sorted()
            #expect(shape.height(week) >= ends[0] - 0.001 && shape.height(week) <= ends[1] + 0.001)
        }
    }

    @Test("a week's number sits under its own point")
    func columns() {
        let shape = shape(8)
        #expect(abs(shape.across(2) - shape.column * 2.5) < 0.001)
    }
}
