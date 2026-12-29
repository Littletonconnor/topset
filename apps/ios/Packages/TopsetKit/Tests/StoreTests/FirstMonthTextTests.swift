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

    /// What a lift's row says: its gain, the words after it and where it is now.
    private func row(_ lift: FirstMonth.Lift) -> [String?] {
        let row = FirstMonthText.row(lift)
        return [row.gained, row.detail, row.now]
    }

    @Test("weight up")
    func weight() throws {
        let press = try lift((60, 10), (80, 10))
        #expect(FirstMonthText.headline(try month(press)) == "Up 20 lb")
        #expect(
            FirstMonthText.detail(try month(press), today: "2027-03-01") == "Machine Chest Press, 10 reps both times")
        #expect(row(press) == ["20 lb", "from 60", "80 lb"])
        #expect(FirstMonthText.figure(press.now, of: press) == "80 lb")
        let more = try lift((60, 10), (80, 11))
        #expect(
            FirstMonthText.detail(try month(more), today: "2027-03-01")
                == "Machine Chest Press, 10 reps then, 11 now")
        #expect(row(more) == ["20 lb", "from 60 × 10", "80 × 11"])
    }

    @Test("reps up, with and without a weight")
    func reps() throws {
        let press = try lift((60, 8), (60, 11))
        #expect(FirstMonthText.headline(try month(press)) == "Up 3 reps")
        #expect(FirstMonthText.detail(try month(press), today: "2027-03-01") == "Machine Chest Press, 60 lb both times")
        #expect(row(press) == ["3 reps", "from 60 × 8", "60 × 11"])
        #expect(FirstMonthText.figure(press.now, of: press) == "11 reps")
        let pushUp = try lift(of: "push-up", tracking: .reps, (nil, 8), (nil, 9))
        #expect(row(pushUp) == ["1 rep", "from 8", "9 reps"])
    }

    @Test("less help on an assisted lift, and a lift that slipped")
    func others() throws {
        let assisted = try lift(of: "assisted-pull-up", tracking: .assistedReps, (60, 8), (40, 8))
        #expect(FirstMonthText.headline(try month(assisted)) == "20 lb less help")
        #expect(row(assisted) == ["20 lb less help", "from 60", "40 lb"])
        let down = try month(try lift((60, 10), (55, 10)))
        #expect(row(try #require(down.others.first)) == [nil, "60 × 10 → 55 × 10", nil])
        #expect(FirstMonthText.headline(down) == "8 workouts done")
        #expect(FirstMonthText.detail(down, today: down.span.opensOn) == "Since November 30")
        #expect(FirstMonthText.detail(down, today: "2027-03-01") == "Nov 30 to Dec 27")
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
