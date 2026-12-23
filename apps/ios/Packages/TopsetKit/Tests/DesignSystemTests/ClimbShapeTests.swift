import CoreGraphics
import Testing

@testable import DesignSystem

@MainActor
@Suite("A block as a climb")
struct ClimbShapeTests {
    private func shape(_ weeks: Int, easy: Set<Int>) -> ClimbShape {
        ClimbShape(
            size: CGSize(width: 370, height: 210), weeks: ClimbShape.heights(weeks: weeks, easy: easy))
    }

    @Test("training weeks climb to the last one and every easy week dips below them all")
    func heights() {
        let heights = ClimbShape.heights(weeks: 8, easy: [4, 8])
        let training = [0, 1, 2, 4, 5, 6].map { heights[$0] }
        #expect(training == training.sorted())
        #expect(training.last == 1)
        #expect(heights[3] < training[0] && heights[7] < training[0])
        #expect(ClimbShape.heights(weeks: 1, easy: []).count == 1)
        #expect(ClimbShape.heights(weeks: 0, easy: []).count == 1)
    }

    @Test("every week is inside the picture, clear of the title and the numbers", arguments: [1, 4, 8, 12, 16])
    func inside(weeks: Int) {
        let shape = shape(weeks, easy: [weeks])
        for week in 0..<weeks {
            let point = shape.point(Double(week))
            #expect(point.x > 0 && point.x < 370)
            #expect(point.y >= 210 * 0.45 && point.y <= 210 - 40)
        }
        #expect(shape.across(shape.ends.lowerBound) <= 0)
        #expect(weeks == 1 || shape.across(shape.ends.upperBound) >= 370)
    }

    @Test("a week's number sits under its own point")
    func columns() {
        let shape = shape(8, easy: [])
        #expect(abs(shape.across(2) - shape.column * 2.5) < 0.001)
    }
}
