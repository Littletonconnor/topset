import Foundation
import Testing
import Training

@testable import Store

@Suite("The lifts that got better in a week")
struct CheckInBuilderGainsTests {
    private let monday = LocalDate.date(from: "2026-12-14") ?? .now

    private func session(_ date: String, _ load: Double?, _ reps: Int, deload: Bool = false) -> Exposure {
        Exposure(localDate: date, sets: [SetInput(type: .working, loadLb: load, reps: reps, rpe: 8)], deload: deload)
    }

    @Test("a lift went up when the week's best set beats the weeks before at no less weight")
    func wentUp() throws {
        let gains = CheckInBuilder.gains(
            [
                "back-squat": [session("2026-12-15", 255, 5), session("2026-12-08", 250, 5)],
                "barbell-row": [session("2026-12-15", 155, 8), session("2026-12-08", 155, 8)],
                // More reps at less weight is a different day, not a stronger one.
                "deadlift": [session("2026-12-15", 275, 12), session("2026-12-08", 315, 5)],
                "overhead-press": [session("2026-12-15", 115, 6)],
            ], from: monday)
        #expect(gains.map(\.exerciseID) == ["back-squat"])
        let squat = try #require(gains.first)
        #expect(squat.start == GoalSet(loadLb: 250, reps: 5))
        #expect(squat.now == GoalSet(loadLb: 255, reps: 5))
    }

    @Test("lifts with a goal come first, then the biggest climb")
    func order() {
        let sessions = { (load: Double) in [session("2026-12-15", load, 5), session("2026-12-08", 200, 5)] }
        let histories = ["back-squat": sessions(205), "barbell-row": sessions(220), "deadlift": sessions(210)]
        #expect(
            CheckInBuilder.gains(histories, from: monday, goals: ["back-squat"]).map(\.exerciseID)
                == ["back-squat", "barbell-row", "deadlift"])
    }

    @Test("a lift with no weight on it goes up by reps")
    func reps() {
        let gains = CheckInBuilder.gains(
            ["pull-up": [session("2026-12-15", nil, 10), session("2026-12-08", nil, 8)]], from: monday)
        #expect(gains.first?.now == GoalSet(loadLb: 0, reps: 10))
    }

    @Test("lighter weeks and sets from months ago are left out")
    func leftOut() {
        #expect(
            CheckInBuilder.gains(
                ["back-squat": [session("2026-12-15", 255, 5), session("2026-12-08", 200, 5, deload: true)]],
                from: monday
            ).isEmpty)
        #expect(
            CheckInBuilder.gains(
                ["back-squat": [session("2026-12-15", 255, 5), session("2026-10-01", 250, 5)]], from: monday
            ).isEmpty)
    }

    @Test("a big muscle with no sets is named beside the one worked most")
    func missing() {
        let bench = session("2026-12-15", 185, 8)
        let six = Exposure(localDate: bench.localDate, sets: Array(repeating: bench.sets[0], count: 6))
        let found = CheckInBuilder.leftOut(["barbell-bench-press": [six]], from: monday)
        #expect(found == .init(group: .back, trained: .chest, sets: 6))
        #expect(CheckInBuilder.leftOut(["barbell-bench-press": [bench]], from: monday) == nil)
    }
}
