import Testing

@testable import Training

@Suite("First month")
struct FirstMonthTests {
    private func exercise(
        _ id: String = "machine-chest-press", pattern: String = "horizontal_push", tracking: Tracking = .weightReps,
        loading: LoadingType = .machine
    ) -> CalibrationExercise {
        CalibrationExercise(
            id: id, loadingType: loading, tracking: tracking, mechanic: .compound, movementPattern: pattern)
    }

    private func day(_ date: String, _ sets: (Double?, Int)...) -> FirstMonth.Day {
        FirstMonth.Day(
            localDate: date, sets: sets.map { SetInput(type: .working, loadLb: $0.0, reps: $0.1, rpe: 8) })
    }

    private func lift(_ exercise: CalibrationExercise, _ days: FirstMonth.Day...) -> FirstMonth.Lift? {
        FirstMonth.lift(exercise, days: days) { _ in true }
    }

    /// Monday, Wednesday and Friday from 30 November.
    private func days(_ count: Int) -> [String] {
        (0..<count).map { LocalDay.adding($0 / 3 * 7 + [0, 2, 4][$0 % 3], to: "2026-11-30") }
    }

    @Test("it opens after 28 days, and Today offers it for a week")
    func opens() throws {
        let span = try #require(FirstMonth.Span(days(12)))
        #expect(span.from == "2026-11-30")
        #expect(span.through == "2026-12-27")
        #expect(!span.hasOpened(on: "2026-12-27"))
        #expect(span.isOffered(on: "2026-12-28"))
        #expect(span.isOffered(on: "2027-01-03"))
        #expect(!span.isOffered(on: "2027-01-04"))
        #expect(span.hasOpened(on: "2027-01-04"))
    }

    @Test("with fewer than 8 workouts by then, it comes with the eighth")
    func waits() throws {
        #expect(FirstMonth.Span(days(7)) == nil)
        #expect(FirstMonth.Span([]) == nil)
        let span = try #require(FirstMonth.Span(days(7) + ["2027-01-06", "2027-01-08"]))
        #expect(span.through == "2027-01-06")
        #expect(span.isOffered(on: "2027-01-06"))
        let month = FirstMonth(span: span, workoutDays: days(7) + ["2027-01-06", "2027-01-08"], lifts: [])
        #expect(month.workouts == 8)
        #expect(month.weeks == [3, 3, 1, 0, 0, 1])
    }

    @Test("outside its week the days at hand rule it out, and never inside it")
    func rulesOut() {
        let steady = days(60)
        let slow = days(3) + (0..<8).map { LocalDay.adding($0 * 9, to: "2027-04-01") }
        for (first, lifted) in [("2026-11-30", steady), ("2026-11-01", steady), ("2026-11-30", slow)] {
            for offset in 0..<200 {
                let today = LocalDay.adding(offset, to: "2026-11-30")
                let done = lifted.filter { $0 <= today }
                let recent = done.filter { LocalDay.daysBetween($0, today) <= 84 }
                let may = FirstMonth.mayBeOffered(on: today, first: first, liftingDays: recent)
                #expect(may || FirstMonth.Span(done)?.isOffered(on: today) != true)
            }
        }
        #expect(!FirstMonth.mayBeOffered(on: "2026-12-27", first: "2026-11-30", liftingDays: days(12)))
        #expect(!FirstMonth.mayBeOffered(on: "2027-01-04", first: "2026-11-30", liftingDays: days(15)))
    }

    @Test("weight for the same reps is the gain")
    func weight() {
        let press = lift(
            exercise(), day("2026-11-30", (60, 10), (60, 9)), day("2026-12-11", (70, 10)),
            day("2026-12-25", (80, 10), (85, 6)))
        #expect(press?.from == .init(loadLb: 60, reps: 10))
        #expect(press?.now == .init(loadLb: 80, reps: 10))
        #expect(press?.change == .weight(20))
        #expect(press?.since == "2026-11-30")
    }

    @Test("more reps at the same weight count as up, and so does a harder set at fewer")
    func reps() {
        let more = lift(exercise(), day("2026-11-30", (60, 8)), day("2026-12-25", (60, 11)))
        #expect(more?.change == .reps(3))
        let harder = lift(exercise(), day("2026-11-30", (60, 12)), day("2026-12-25", (70, 9)))
        #expect(harder?.change == .weight(10))
        #expect(harder?.now.reps == 9)
        let same = lift(exercise(), day("2026-11-30", (60, 12)), day("2026-12-25", (60, 12)))
        #expect(same?.change == .same)
        let down = lift(exercise(), day("2026-11-30", (60, 12)), day("2026-12-25", (60, 9)))
        #expect(down?.change == .down)
        #expect(down?.isUp == false)
    }

    @Test("now is the best of the last three workouts, so one off day hides nothing")
    func offDay() {
        let press = lift(
            exercise(), day("2026-11-30", (60, 10)), day("2026-12-04", (90, 10)), day("2026-12-11", (75, 10)),
            day("2026-12-18", (80, 10)), day("2026-12-25", (65, 10)))
        #expect(press?.now.loadLb == 80)
    }

    @Test("it starts from the first day the lift had found its weight")
    func found() {
        let days = [day("2026-11-30", (30, 15)), day("2026-12-04", (60, 10)), day("2026-12-25", (80, 10))]
        let press = FirstMonth.lift(exercise(), days: days) { $0 >= 1 }
        #expect(press?.since == "2026-12-04")
        #expect(press?.change == .weight(20))
        #expect(FirstMonth.lift(exercise(), days: days) { $0 >= 2 } == nil)
        #expect(FirstMonth.lift(exercise(), days: days) { _ in false } == nil)
    }

    @Test("bodyweight lifts count reps, assisted ones count help taken off, holds are left out")
    func kinds() {
        let pushUp = FirstMonth.lift(
            exercise("push-up", tracking: .reps, loading: .bodyweight),
            days: [day("2026-11-30", (nil, 8)), day("2026-12-25", (nil, 14))]
        ) { _ in false }
        #expect(pushUp?.change == .reps(6))
        let assisted = lift(
            exercise("assisted-pull-up", pattern: "vertical_pull", tracking: .assistedReps),
            day("2026-11-30", (60, 8), (70, 8)), day("2026-12-25", (40, 8)))
        #expect(assisted?.from.loadLb == 60)
        #expect(assisted?.change == .weight(20))
        let plank = exercise("plank", pattern: "core_anti_extension", tracking: .time, loading: .time)
        #expect(lift(plank, day("2026-11-30", (nil, 1)), day("2026-12-25", (nil, 1))) == nil)
    }

    @Test("the big one is the press, pull, squat or hinge that grew most for its size")
    func best() throws {
        let press = lift(exercise(), day("2026-11-30", (60, 10)), day("2026-12-25", (80, 10)))
        let legPress = lift(
            exercise("leg-press", pattern: "squat"), day("2026-11-30", (140, 10)), day("2026-12-25", (170, 10)))
        let raise = lift(
            exercise("lateral-raise", pattern: "lateral_raise"), day("2026-11-30", (5, 12)), day("2026-12-25", (10, 12))
        )
        let curl = lift(
            exercise("curl", pattern: "elbow_flexion"), day("2026-11-30", (20, 12)), day("2026-12-25", (20, 9)))
        let row = lift(
            exercise("row", pattern: "horizontal_pull"), day("2026-11-30", (70, 8)), day("2026-12-25", (70, 12)))
        let span = try #require(FirstMonth.Span(days(12)))
        let lifts = [curl, row, raise, legPress, press].compactMap(\.self)
        let month = FirstMonth(span: span, workoutDays: days(12), lifts: lifts)
        #expect(month.best?.id == "machine-chest-press")
        #expect(month.others.map(\.id) == ["lateral-raise", "leg-press", "row", "curl"])
        #expect(month.weeks == [3, 3, 3, 3])
        // Reps on a main lift lead before weight on a small one.
        let few = FirstMonth(span: span, workoutDays: days(12), lifts: [raise, row].compactMap(\.self))
        #expect(few.best?.id == "row")
        let none = FirstMonth(span: span, workoutDays: days(12), lifts: [curl].compactMap(\.self))
        #expect(none.best == nil)
        #expect(none.others.count == 1)
    }
}
