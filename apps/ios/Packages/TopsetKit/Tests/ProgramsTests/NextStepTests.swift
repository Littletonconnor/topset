import Contracts
import DesignSystem
import Foundation
import Testing

@testable import Programs
@testable import Store
@testable import Training

@MainActor
@Suite("The one thing for next week")
struct NextStepTests {
    private func slot(_ key: String, _ id: String, sets: Int) -> Prescription {
        Prescription(slotKey: key, exerciseID: id, sets: sets, reps: WireRange(min: 6, max: 8), target: .rpe)
    }

    private func advice(_ step: CoachFix.Step, changes: [ChangeOp] = []) -> CoachAdvice {
        var fix = CoachFix(step)
        fix.changes = changes
        fix.days = [.init(name: "Upper A", weekday: .tue)]
        var answer = CoachAnswer(kind: .moreSets, key: "more_sets:shoulders")
        answer.exerciseId = "overhead-press"
        answer.group = .shoulders
        answer.set = GoalSet(loadLb: 105, reps: 6)
        answer.weeks = 3
        return CoachAdvice(answer, fix: fix)
    }

    @Test("more sets say how many, why, and the days they land on with a gold plate each")
    func moreSets() {
        let plan = ProgramSpec(
            name: "Upper Lower", goal: "muscle", weeks: 6,
            days: [
                ProgramDay(
                    dayKey: "a", name: "Upper A", weekday: .tue, prescriptions: [slot("a.1", "overhead-press", sets: 3)]
                ),
                ProgramDay(
                    dayKey: "b", name: "Lower", weekday: .thu, prescriptions: [slot("b.1", "back-squat", sets: 3)]),
                ProgramDay(
                    dayKey: "c", name: "Upper B", weekday: .fri, prescriptions: [slot("c.1", "lateral-raise", sets: 3)]),
            ])
        let advice = advice(
            .addSets(2),
            changes: ["a.1", "c.1"].map { .updatePrescription(slotKey: $0, set: PrescriptionPatch(sets: 4)) })
        let days = NextStep.days(advice, in: plan)
        #expect(
            days == [
                .init(id: "a", title: "Tuesday", detail: "4 sets, was 3", sets: .init(now: 4, before: 3)),
                .init(
                    id: "c", title: "Friday", detail: "\(Catalog.name("lateral-raise"))\n4 sets, was 3",
                    sets: .init(now: 4, before: 3)),
            ])
        let words = NextStep(advice, proof: nil, days: days)
        #expect(words.title == "2 more sets for shoulders")
        #expect(words.detail == "Overhead Press hasn’t beaten 105 × 6 in 3 weeks.")
        #expect(words.picture == .lifter("overhead-press"))
        #expect([words.yes, words.no, words.why] == ["Add 2 sets", "Not now", "See why"])
    }

    @Test("a fix with no days to count says what it does")
    func otherFix() {
        let words = NextStep(advice(.restLonger(180)), proof: nil, days: [])
        #expect(words.ground.count == 1)
        #expect(words.ground.first?.id == "fix")
    }

    @Test("with nothing to change there is nothing to answer")
    func nothing() {
        let week = WeeklyCheckIn(
            programID: "prg_1", programName: "Upper Lower", week: 3, weeks: 6, firstDay: .now, lastDay: .now,
            daysDone: 4, daysPlanned: 4, goals: [], muscles: [])
        let words = NextStep(week)
        #expect(words.title == "Same plan")
        #expect(words.yes == nil && words.no == nil && words.why == nil)
    }
}
