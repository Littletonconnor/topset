import DesignSystem
import Testing
import Training

@testable import History

@MainActor
@Suite("The first month as pins")
struct FirstMonthPinsTests {
    private func plates(_ then: Double, _ now: Double) -> [Int] {
        let counts = FirstMonthPins.plates(then, now)
        return [counts.then, counts.now]
    }

    @Test("each plate stands for the same weight, ten at most")
    func scale() {
        #expect(plates(60, 80) == [6, 8])
        #expect(plates(140, 170) == [7, 9])
        #expect(plates(8, 10) == [8, 10])
        #expect(plates(60, 40) == [6, 4])
    }

    @Test("a small gain still gets a plate, and nothing stands on an empty pin")
    func small() {
        #expect(plates(200, 202.5) == [8, 9])
        #expect(plates(5, 100) == [1, 10])
    }

    private func month(now: (Double, Int)) throws -> FirstMonth {
        let press = CalibrationExercise(
            id: "machine-chest-press", loadingType: .machine, tracking: .weightReps, mechanic: .compound,
            movementPattern: "horizontal_push")
        let days = (0..<8).map { "2026-11-3\($0 / 8)" }
        let lift = try #require(
            FirstMonth.lift(
                press,
                days: [("2026-11-30", (60.0, 10)), ("2026-12-25", now)].map { date, set in
                    FirstMonth.Day(
                        localDate: date, sets: [SetInput(type: .working, loadLb: set.0, reps: set.1, rpe: 8)])
                }
            ) { _ in true })
        return FirstMonth(span: try #require(FirstMonth.Span(days)), workoutDays: days, lifts: [lift])
    }

    @Test("the lift that went up stands on day 1 beside now, what it gained in gold")
    func gained() throws {
        let month = try month(now: (80, 10))
        #expect(
            FirstMonthPins.pins(month, today: month.span.opensOn) == [
                .init(id: "then", label: "Day 1", detail: "60 lb", done: 6, spoken: "Day 1, 60 lb"),
                .init(id: "now", label: "Now", detail: "80 lb", done: 8, best: 2, spoken: "Now, 80 lb"),
            ])
    }

    @Test("with nothing up yet, a pin for each week")
    func weeks() throws {
        let month = try month(now: (60, 10))
        let pins = FirstMonthPins.pins(month, today: month.span.opensOn)
        #expect(pins.first == .init(id: "0", label: "Week 1", done: 8, spoken: "Week 1, 8 workouts"))
        #expect(pins.count == 4)
    }
}
