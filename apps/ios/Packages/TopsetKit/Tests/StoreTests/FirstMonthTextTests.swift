import Testing
import Training

@testable import Store

@Suite("First month's words")
struct FirstMonthTextTests {
    private func lift(
        of id: String = "machine-chest-press", tracking: Tracking = .weightReps, _ from: (Double?, Int),
        _ now: (Double?, Int)
    ) throws -> FirstMonth.Lift {
        let exercise = CalibrationExercise(
            id: id, loadingType: tracking == .reps ? .bodyweight : .machine, tracking: tracking, mechanic: .compound,
            movementPattern: "horizontal_push")
        let days = [("2026-12-04", from), ("2026-12-25", now)].map { date, set in
            FirstMonth.Day(localDate: date, sets: [SetInput(type: .working, loadLb: set.0, reps: set.1, rpe: 8)])
        }
        return try #require(FirstMonth.lift(exercise, days: days) { _ in true })
    }

    private func month(_ lifts: FirstMonth.Lift...) throws -> FirstMonth {
        let days = (0..<8).map { "2026-11-3\($0 / 8)" }
        return FirstMonth(span: try #require(FirstMonth.Span(days)), workoutDays: days, lifts: lifts)
    }

    @Test("weight up")
    func weight() throws {
        let press = try lift((60, 10), (80, 10))
        #expect(FirstMonthText.headline(try month(press)) == "Machine Chest Press is up 20 lb")
        #expect(FirstMonthText.subhead(press) == "10 reps both times.")
        #expect(FirstMonthText.detail(press) == "60 → 80 lb")
        #expect(FirstMonthText.gain(press) == "+20 lb")
        #expect(FirstMonthText.figure(press.now, of: press) == "80 lb")
        let more = try lift((60, 10), (80, 11))
        #expect(FirstMonthText.subhead(more) == "10 reps then, 11 now.")
        #expect(FirstMonthText.detail(more) == "60 × 10 → 80 × 11")
    }

    @Test("reps up, with and without a weight")
    func reps() throws {
        let press = try lift((60, 8), (60, 11))
        #expect(FirstMonthText.headline(try month(press)) == "Machine Chest Press is up 3 reps")
        #expect(FirstMonthText.subhead(press) == "60 lb both times.")
        #expect(FirstMonthText.detail(press) == "60 lb: 8 → 11 reps")
        #expect(FirstMonthText.figure(press.now, of: press) == "11 reps")
        let pushUp = try lift(of: "push-up", tracking: .reps, (nil, 8), (nil, 9))
        #expect(FirstMonthText.detail(pushUp) == "8 → 9 reps")
        #expect(FirstMonthText.gain(pushUp) == "+1 rep")
    }

    @Test("less help on an assisted lift, and a lift that slipped")
    func others() throws {
        let assisted = try lift(of: "assisted-pull-up", tracking: .assistedReps, (60, 8), (40, 8))
        #expect(FirstMonthText.detail(assisted) == "60 → 40 lb of help")
        #expect(FirstMonthText.gain(assisted) == "\u{2212}20 lb")
        let down = try lift((60, 10), (55, 10))
        #expect(FirstMonthText.gain(down) == nil)
        #expect(FirstMonthText.headline(try month(down)) == "8 workouts done")
    }

    @Test("day 1 is named by its date when the lift started later, and Now ends with its week")
    func days() throws {
        let press = try lift((60, 10), (80, 10))
        let month = try month(press)
        #expect(FirstMonthText.start(press, in: month) != "Day 1")
        #expect(FirstMonthText.end(month, today: month.span.opensOn) == "Now")
        #expect(FirstMonthText.end(month, today: "2027-03-01") != "Now")
    }
}
