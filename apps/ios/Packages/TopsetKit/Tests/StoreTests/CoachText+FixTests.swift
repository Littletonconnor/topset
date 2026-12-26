import Contracts
import Foundation
import Testing
import Training

@testable import Store

@Suite("The coach's fix in words")
struct CoachTextFixTests {
    private var chest: CoachAnswer {
        var answer = CoachAnswer(kind: .moreSets, key: "more_sets:chest")
        answer.group = .chest
        answer.exerciseId = "barbell-bench-press"
        answer.set = GoalSet(loadLb: 195, reps: 6)
        answer.from = 6
        answer.to = 10
        answer.cleared = .init(left: 1, restS: 200, weightLbWeek: 0.5)
        return answer
    }

    private var newLift: CoachAdvice {
        var fix = CoachFix(
            .addLift(
                Prescription(
                    slotKey: "", exerciseID: "incline-dumbbell-bench-press", sets: 4,
                    reps: WireRange(min: 8, max: 12), target: .rpe, rpe: WireRange(min: 8, max: 9))))
        fix.days = [.init(name: "Upper B", weekday: .fri)]
        fix.minutes = 10
        return CoachAdvice(chest, fix: fix)
    }

    @Test("a new lift says its sets, its day and how much longer the day gets")
    func added() {
        let fix = CoachText.fix(newLift)
        #expect(fix.title == "Incline Dumbbell Bench Press")
        #expect(fix.detail.hasSuffix("Friday, +10 min"))
        #expect(CoachText.button(newLift) == "Add to Upper B")
        #expect(CoachText.decline(chest) == "Not now")
    }

    @Test("once taken it names the set that will show it worked, two weeks on")
    func done() throws {
        let at = try #require(Calendar.current.date(from: DateComponents(year: 2026, month: 12, day: 20, hour: 12)))
        let taken = CoachMemory.Taken(programID: "prg_1", week: 3, at: at, advice: newLift, entryIDs: [])
        let done = CoachText.done(taken)
        #expect(done.title == "Added to Upper B")
        let day = at.addingTimeInterval(14 * 86_400).formatted(.dateTime.month(.wide).day())
        #expect(done.detail == "Look for 195 × 7 on Barbell Bench Press by \(day)")
    }

    @Test("what was ruled out shows its number, and nothing unknown is claimed")
    func cleared() {
        #expect(CoachText.cleared(chest).map(\.title) == ["Effort", "Rest", "Weight"])
        #expect(CoachText.cleared(chest).first?.detail == "1 rep left on most sets")
        #expect(CoachText.cleared(CoachAnswer(kind: .tired, key: "tired")).isEmpty)
    }

    @Test("the picture says the sets now and what to aim for")
    func sets() {
        #expect(CoachText.setsNow(chest)?.now == "6 sets a week now.")
        #expect(CoachText.setsNow(CoachAnswer(kind: .tired, key: "tired")) == nil)
    }
}
