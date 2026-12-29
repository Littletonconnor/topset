import Testing

@testable import DesignSystem
@testable import Programs

@Suite("A program's weeks as pins")
struct ProgramPinsTests {
    private func week(_ done: Int, best: Int = 0, easy: Bool = false) -> ProgramPins.Week {
        .init(done: done, best: best, planned: 4, isEasy: easy)
    }

    @Test("white plates stand on this week and the ones after, never on a week that is over")
    func ahead() {
        let pins = ProgramPins([week(3), week(2, best: 1), week(0)], current: 2, ahead: 2).pins
        #expect(pins.map(\.plates.count) == [3, 4, 4])
        #expect(pins[1].plates == [.done, .best, .ahead, .ahead])
        #expect(pins[1].spoken == "Week 2, this week, 2 of 4 workouts done, 1 with a new best")
        #expect(pins[2].spoken == "Week 3")
        #expect(ProgramPins([week(3)], current: nil, ahead: nil).pins[0].plates.count == 3)
    }

    @Test("phases count their own weeks and stand apart, the one with the week shown on")
    func phases() {
        let pins = ProgramPins(
            [week(4), week(4), week(1)], current: 3, ahead: 3,
            phases: [.init(name: "Build", weeks: 2), .init(name: "Peak", weeks: 1)])
        #expect(pins.pins.map(\.label) == ["1", "2", "1"])
        #expect(pins.pins.map(\.startsGroup) == [false, false, true])
        #expect(pins.groups(selected: 3).map(\.isOn) == [false, true])
        #expect(pins.groups(selected: nil).map(\.isOn) == [false, false])
    }
}
