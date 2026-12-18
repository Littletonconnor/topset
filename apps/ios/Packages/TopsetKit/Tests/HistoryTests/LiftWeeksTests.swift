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

    @Test("no history: no weeks, nothing last")
    func empty() {
        let weeks = LiftWeeks(ExerciseHistory(sessions: []), now: now)
        #expect(weeks.trained == 0)
        #expect(weeks.last == nil)
    }

    @Test("weekly for ten weeks: once a week on the same day, the dots start at the first session")
    func weekly() {
        let weeks = LiftWeeks(history(stride(from: 63, through: 0, by: -7).map { $0 }), now: now)
        let weekday = Calendar.iso.component(.weekday, from: now)
        #expect(weeks.trained == 10)
        #expect(weeks.weeks.count <= 11)
        #expect(weeks.detail == "About once a week, mostly on \(LiftWeeks.weekdays[weekday - 1]).")
        #expect(weeks.ago == "Today")
        #expect(weeks.rows.count == 1)
    }

    @Test("twice in a week counts once; no usual day when they're spread")
    func twice() {
        let weeks = LiftWeeks(history([1, 0]), now: now)
        let sessions = weeks.weeks.map(\.sessions).max()
        #expect(LiftWeeks.usualDay([2, 3, 4]) == nil)
        #expect(LiftWeeks.usualDay([2, 2, 4]) == 2)
        #expect(sessions == 2)
        #expect(weeks.trained == 1)
    }

    @Test("a light week still counts as lifted: one green dot, no grey")
    func light() {
        let weeks = LiftWeeks(history([0], rpe: 5), now: now)
        #expect(weeks.weeks.map(\.kind) == [.trained])
        #expect(weeks.trained == 1)
    }

    @Test("a lift first done this week: 1 this week, never 1 of the last 1 weeks")
    func firstWeek() {
        let weeks = LiftWeeks(history([0]), now: now)
        #expect(weeks.trained == 1)
        #expect(weeks.ofWeeks == "this week")
    }

    @Test("never more than 26 weeks, two rows of 13, and a week off is a ring")
    func capped() {
        let weeks = LiftWeeks(history([300, 14, 0]), now: now)
        let offs = weeks.weeks.filter { $0.kind == .off }.count
        let rowSizes = weeks.rows.map(\.weeks.count)
        #expect(weeks.weeks.count == LiftWeeks.span)
        #expect(offs >= 23)
        #expect(rowSizes == [13, 13])
    }
}
