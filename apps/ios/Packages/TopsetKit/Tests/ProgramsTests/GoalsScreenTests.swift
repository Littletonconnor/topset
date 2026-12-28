import Foundation
import Testing
import Training

@testable import Programs
@testable import Store

@MainActor
@Suite("Goals screen")
struct GoalsScreenTests {
    static let by = DateComponents(calendar: .current, year: 2027, month: 1, day: 3).date ?? .now
    static let offer = ProgramGoal.Offer(
        start: GoalSet(loadLb: 240, reps: 5),
        choices: BlockGoals.choices(.init(startMaxLb: 280, lbPerWeek: 5, weeks: 6, reps: 5, stepLb: 5)), weeks: 5,
        isOwnPace: true)

    static func goal(_ status: GoalStatus? = nil, isSet: Bool = true, offer: ProgramGoal.Offer? = offer) -> ProgramGoal
    {
        ProgramGoal(
            exerciseID: "back-squat", name: "Back Squat", reps: 5,
            current: isSet ? GoalSet(loadLb: 265, reps: 5) : nil, status: status, offer: offer)
    }

    static func goals(_ goals: [ProgramGoal], weeksDone: Int = 0, isPast: Bool = false) -> ProgramGoals {
        ProgramGoals(goals: goals, by: by, weeksDone: weeksDone, isPast: isPast)
    }

    @Test("the page opens on the day the goals are due, then says what on pace means")
    func due() throws {
        let start = Self.goals([Self.goal()])
        let day = GoalText.day(Self.by)
        #expect(GoalsScreen.title(start) == "Lift these by \(day)")
        #expect(GoalsScreen.detail(start, program: "Upper Lower") == "Your goals for Upper Lower")
        #expect(try #require(GoalsScreen.footer(start)).hasPrefix("Set from how fast each lift"))
        let later = Self.goals([Self.goal(.onPace)], weeksDone: 3)
        #expect(try #require(GoalsScreen.footer(later)).hasPrefix("On pace means you’ll get there by \(day)"))
        let past = Self.goals([Self.goal(.behind)], weeksDone: 5, isPast: true)
        #expect(GoalsScreen.title(past) == "Your goals ran to \(day)")
        #expect(GoalsScreen.footer(past) == nil)
    }

    @Test("before a lift has a set, the first workout comes first, and a goal can still be set by hand")
    func noSets() throws {
        let goals = Self.goals([Self.goal(isSet: false, offer: nil)])
        #expect(GoalsScreen.title(goals) == "Your goals come from your first sets")
        #expect(GoalsScreen.detail(goals, program: "Upper Lower") == "Train each lift once")
        #expect(try #require(GoalsScreen.footer(goals)).hasSuffix("Tap one to set it now."))
    }
}
