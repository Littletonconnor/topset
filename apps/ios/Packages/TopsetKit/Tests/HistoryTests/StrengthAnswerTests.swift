import Contracts
import Foundation
import Testing
import Training

@testable import History
@testable import Store

@Suite("Am I getting stronger")
struct StrengthAnswerTests {
    private let calendar: Calendar
    private let now: Date

    init() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .current
        self.calendar = calendar
        now = try #require(calendar.date(from: DateComponents(year: 2026, month: 12, day: 20, hour: 12)))
    }

    /// A lift's workouts by month and day: the weight of a set, and its reps.
    private func lift(
        _ id: String, _ sessions: [(month: Int, day: Int, load: Double)], reps: [Int] = [], assisted: Bool = false
    ) throws -> StrengthAnswer.Lift {
        let traits = ExerciseTraits(
            tracking: assisted ? .assistedReps : .weightReps, loadingType: assisted ? .machine : .barbell,
            laterality: .bilateral)
        let entries = sessions.enumerated().map { index, session in
            let day = DateComponents(year: 2026, month: session.month, day: session.day, hour: 9)
            let set = SetInput(
                type: .working, loadLb: session.load, reps: reps.isEmpty ? 5 : reps[index], rpe: nil)
            return LiftTrend.Entry(
                exerciseID: id, workoutID: "\(id)-\(index)", date: calendar.date(from: day) ?? .distantPast, sets: [set]
            )
        }
        let trend = try #require(LiftTrend.build(entries, bodyweightLb: 180) { _ in (traits, .short) }[id])
        return StrengthAnswer.Lift(trend: trend, number: LiftNumber(trend.history, bodyweight: false))
    }

    private func answer(_ lifts: [StrengthAnswer.Lift]) -> StrengthAnswer? {
        StrengthAnswer(lifts, now: now, calendar: calendar)
    }

    @Test("compares the lifts done lately with the end of October, and names the one that moved most")
    func stronger() throws {
        let squat = try lift("back-squat", [(9, 1, 240), (10, 28, 260), (12, 15, 280)])
        let answer = try #require(
            answer([
                squat, lift("barbell-bench-press", [(10, 20, 200), (12, 16, 205)]),
                lift("barbell-row", [(10, 20, 150), (12, 16, 150)]),
                // Not trained since October, so it says nothing about now.
                lift("deadlift", [(9, 1, 300), (10, 20, 340)]),
            ]))
        #expect(answer.verdict == .stronger)
        #expect(answer.title == "2 of 3 lifts up")
        #expect(answer.detail(name: "Back Squat") == "Since October. Back Squat most, 20 lb")
        #expect(answer.exerciseID == "back-squat")
        #expect(answer.compared == ["back-squat", "barbell-bench-press", "barbell-row"])
        // What the lift's own row in the list under it says.
        #expect(LiftGain(squat.number, now: now, calendar: calendar) == answer.gain)
    }

    @Test("the lift named has the biggest number on the page, though a light press moved a larger share")
    func biggestNumber() throws {
        let answer = try #require(
            answer([
                lift("overhead-press", [(10, 28, 100), (12, 15, 105)]),
                lift("leg-press", [(10, 20, 600), (12, 16, 610)]),
            ]))
        #expect(answer.exerciseID == "leg-press")
        #expect(answer.detail(name: "Leg Press") == "Since October. Leg Press most, 10 lb")
    }

    @Test("someone who started last month is compared with then")
    func newer() throws {
        let answer = try #require(
            answer([
                lift("back-squat", [(11, 10, 135), (12, 15, 150)]),
                lift("barbell-bench-press", [(11, 11, 95), (12, 16, 100)]),
            ]))
        #expect(answer.title == "2 of 2 lifts up")
        #expect(answer.detail(name: "Back Squat") == "Since November. Back Squat most, 15 lb")
    }

    @Test("a lighter spell says how it comes back, and the same weights are level")
    func notStronger() throws {
        let lighter = try #require(
            answer([
                lift("back-squat", [(10, 28, 300), (12, 1, 270), (12, 8, 270), (12, 15, 270)]),
                lift("barbell-bench-press", [(10, 20, 200), (12, 2, 195), (12, 9, 195), (12, 16, 195)]),
            ]))
        #expect(lighter.title == "2 of 2 lifts down")
        #expect(lighter.detail(name: "Back Squat") == "Since October. Steady weeks bring it back.")
        let level = try #require(
            answer([
                lift("back-squat", [(10, 28, 300), (12, 15, 300)]),
                lift("barbell-bench-press", [(10, 20, 200), (12, 16, 200)]),
            ]))
        #expect(level.title == "Holding steady")
        #expect(level.detail(name: "Back Squat") == "Since October")
    }

    @Test("fewer pounds for more reps isn't going backwards")
    func moreReps() throws {
        let answer = try #require(
            answer([
                lift("back-squat", [(10, 28, 250), (12, 1, 235), (12, 8, 235), (12, 15, 235)], reps: [5, 9, 9, 9]),
                lift(
                    "barbell-bench-press", [(10, 20, 200), (12, 2, 190), (12, 9, 190), (12, 16, 190)],
                    reps: [5, 8, 8, 8]),
            ]))
        #expect(answer.verdict == .level)
        #expect(answer.detail(name: "Back Squat") == "Since October")
    }

    @Test("less help on an assisted lift is progress, in those words")
    func assisted() throws {
        let answer = try #require(
            answer([
                lift("assisted-pull-up", [(10, 28, 60), (12, 15, 40)], assisted: true),
                lift("barbell-row", [(10, 20, 150), (12, 16, 150)]),
            ]))
        #expect(answer.title == "1 of 2 lifts up")
        #expect(answer.detail(name: "Assisted Pull-Up") == "Since October. Assisted Pull-Up most, 20 lb less help")
    }

    @Test("one lift, or nothing before this month, says nothing")
    func tooEarly() throws {
        #expect(try answer([lift("back-squat", [(10, 28, 300), (12, 15, 310)])]) == nil)
        #expect(
            try answer([
                lift("back-squat", [(12, 1, 135), (12, 15, 150)]), lift("deadlift", [(12, 2, 185), (12, 16, 200)]),
            ]) == nil)
    }
}
