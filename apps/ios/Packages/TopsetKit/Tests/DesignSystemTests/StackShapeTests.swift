import CoreGraphics
import Testing

@testable import DesignSystem

@MainActor
@Suite("A block as stacks of plates")
struct StackShapeTests {
    @Test(
        "a full stack stays on its pin, clear of the words over it and the numbers under it",
        arguments: [(1, 1), (4, 3), (8, 5), (12, 6), (16, 7)])
    func inside(weeks: Int, planned: Int) {
        let shape = StackShape(size: CGSize(width: 358, height: 224), weeks: weeks, planned: planned)
        #expect(shape.top >= 84)
        for week in 1...weeks {
            let foot = shape.plate(week: week, place: 0, easy: false)
            let head = shape.plate(week: week, place: planned - 1, easy: false)
            #expect(foot.maxY <= shape.ground && head.minY > shape.top)
            #expect(foot.minX >= 0 && foot.maxX <= 358)
            #expect(foot.width < shape.column)
        }
    }

    @Test("every week shows its number until they no longer fit, then every second one clear of the week shown")
    func numbers() {
        func shown(_ weeks: Int, beside week: Int?) -> [Int] {
            let shape = StackShape(size: CGSize(width: 370, height: 224), weeks: weeks, planned: 4)
            return (1...weeks).filter { shape.numbers($0, beside: week) }
        }
        #expect(shown(12, beside: 3) == Array(1...12))
        #expect(shown(26, beside: nil) == Array(stride(from: 1, through: 25, by: 2)))
        #expect(shown(26, beside: 12) == [1, 3, 5, 7, 9, 12, 15, 17, 19, 21, 23, 25])
        #expect(shown(52, beside: 52).last == 52)
    }

    @Test("an easy week's plates are smaller, on the same pin")
    func easy() {
        let shape = StackShape(size: CGSize(width: 358, height: 224), weeks: 8, planned: 4)
        let (full, light) = (
            shape.plate(week: 4, place: 0, easy: false), shape.plate(week: 4, place: 0, easy: true)
        )
        #expect(light.width < full.width)
        #expect(abs(light.midX - full.midX) < 0.001)
    }

    @Test("phases stand apart by one gap, and every pin keeps to the picture")
    func phases() {
        let shape = StackShape(size: CGSize(width: 370, height: 236), weeks: 11, planned: 4, phases: [4, 4, 3])
        #expect(abs(shape.across(2) - shape.across(1) - shape.column) < 0.001)
        #expect(abs(shape.across(5) - shape.across(4) - shape.column - StackShape.phaseGap) < 0.001)
        #expect(abs(shape.across(9) - shape.across(8) - shape.column - StackShape.phaseGap) < 0.001)
        #expect(abs(shape.across(11) + shape.column / 2 - (370 - StackShape.margin)) < 0.001)
    }

    @Test("a day's name stands clear of its pin and under the words at the top", arguments: 1...6)
    func names(lifts: Int) {
        let shape = StackShape(size: CGSize(width: 358, height: 256), weeks: 7, planned: 6)
        #expect(shape.pinTop(over: 6) == shape.top)
        // Half a line of text is 8 points.
        #expect(shape.tagHeight(over: lifts) + 8 < shape.pinTop(over: lifts))
        #expect(shape.tagHeight(over: lifts) - 8 > 66)
    }

    @Test("a runner on a day that also lifts stays under the words at the top", arguments: 1...8)
    func runner(lifts: Int) {
        let peg = WeekStacks.Peg(letter: "M", lifts: lifts, isSolid: true, isToday: true, tag: "Upper", hasRun: true)
        let shape = WeekStacks.shape(of: [peg], in: CGSize(width: 358, height: WeekStacks.height))
        // The words end 57 points down, and the runner is 44 tall.
        #expect(shape.runnerHeight(over: lifts) - 22 > 57)
    }
}
