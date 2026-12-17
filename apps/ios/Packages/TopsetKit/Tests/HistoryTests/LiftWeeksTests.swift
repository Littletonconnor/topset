import Foundation
import Store
import Testing
import Training

@testable import History

@MainActor
@Suite("Lift weeks: in how many recent weeks the lift was done")
struct LiftWeeksTests {
    let traits = ExerciseTraits(tracking: .weightReps, loadingType: .barbell, laterality: .bilateral)
    let now = Date(timeIntervalSince1970: 1_800_000_000)

    func day(_ daysAgo: Int) -> Date { now.addingTimeInterval(-Double(daysAgo) * 86_400) }

    func history(_ days: [Int], rpe: Double = 8) -> ExerciseHistory {
        ExerciseHistory(
            days.map { offset in
                (
                    id: "s\(offset)", date: day(offset),
                    sets: Array(repeating: SetInput(type: .working, loadLb: 200, reps: 5, rpe: rpe), count: 4)
                )
            }, traits: traits)
    }

    @Test("no history: no bars, nothing last")
    func empty() {
        let weeks = LiftWeeks(ExerciseHistory(sessions: []), now: now)
        #expect(weeks.trained == 0)
        #expect(weeks.last == nil)
    }

    @Test("weekly for ten weeks: once a week, the bars start at the first session")
    func weekly() {
        let weeks = LiftWeeks(history(stride(from: 63, through: 0, by: -7).map { $0 }), now: now)
        #expect(weeks.trained == 10)
        #expect(weeks.bars.count <= 11)
        #expect(weeks.detail == "About once a week, 4 hard sets each time.")
        #expect(weeks.ago == "Today")
    }

    @Test("a lift first done this week: 1 this week, never 1 of the last 1 weeks")
    func firstWeek() {
        let weeks = LiftWeeks(history([0]), now: now)
        #expect(weeks.trained == 1)
        #expect(weeks.ofWeeks == "this week")
    }

    @Test("never more than 26 weeks, and a week off is a dot")
    func capped() {
        let weeks = LiftWeeks(history([300, 14, 0]), now: now)
        let offs = weeks.bars.filter { $0.kind == .off }.count
        #expect(weeks.bars.count == LiftWeeks.span)
        #expect(offs >= 23)
    }
}
