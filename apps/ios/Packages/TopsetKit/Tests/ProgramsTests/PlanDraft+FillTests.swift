import Contracts
import Testing
import Training

@testable import Programs
@testable import Store

@MainActor
@Suite("Building a program: fill these days for me")
struct PlanDraftFillTests {
    @Test("empty days take the ready-made week's lifts; a day with lifts and a typed name stay")
    func fill() throws {
        let draft = PlanDraft.blank(goal: .muscle, experience: .intermediate) { _ in nil }
        let first = try #require(draft.plan.days.first?.dayKey)
        let bench = try #require(Catalog.exercise("barbell-bench-press"))
        draft.add([bench], to: first)
        draft.rename(draft.plan.days[1].dayKey, to: "Leg day")
        let ready = try #require(ReadyProgram.make(draft.fillWant, for: draft.fillInput(nil)))
        draft.fillEmptyDays(from: ready.plan)
        #expect(!draft.hasEmptyDays)
        #expect(draft.plan.days[0].prescriptions.map(\.exerciseID) == ["barbell-bench-press"])
        #expect(draft.plan.days[1].name == "Leg day")
        let keys = draft.plan.days.flatMap { $0.prescriptions.map(\.slotKey) }
        #expect(Set(keys).count == keys.count)
    }

    /// Six days of strength, which the ready-made week has five of.
    private func sixDays() -> PlanDraft {
        let draft = PlanDraft.blank(goal: .strength, experience: .intermediate) { _ in nil }
        draft.setWeekdays(ReadyProgram.usualDays(6))
        return draft
    }

    @Test("a week longer than the ready-made one is filled to its last day, first with the day that was left out")
    func longerWeek() throws {
        let draft = sixDays()
        let first = try #require(draft.plan.days.first?.dayKey)
        draft.add([try #require(Catalog.exercise("barbell-bench-press"))], to: first)
        let ready = try #require(ReadyProgram.make(draft.fillWant, for: draft.fillInput(nil)))
        #expect(draft.plan.days.count == 6 && ready.plan.days.count == 5)
        draft.fillEmptyDays(from: ready.plan)
        #expect(!draft.hasEmptyDays && draft.isFilled)
        let last = try #require(draft.plan.days.last)
        #expect(last.name == ready.plan.days[0].name)
        #expect(last.prescriptions.map(\.exerciseID) == ready.plan.days[0].prescriptions.map(\.exerciseID))
    }

    @Test("with every day empty, the day over repeats one from two days before")
    func longerWeekFromNothing() throws {
        let draft = sixDays()
        let ready = try #require(ReadyProgram.make(draft.fillWant, for: draft.fillInput(nil)))
        draft.fillEmptyDays(from: ready.plan)
        #expect(!draft.hasEmptyDays)
        #expect(
            draft.plan.days[5].prescriptions.map(\.exerciseID) == draft.plan.days[3].prescriptions.map(\.exerciseID))
    }

    @Test("a week with some days empty says what is left before the review")
    func whatIsLeft() throws {
        let draft = sixDays()
        #expect(draft.emptyDaysNote == nil)
        let bench = try #require(Catalog.exercise("barbell-bench-press"))
        for day in draft.plan.days.dropLast(2) { draft.add([bench], to: day.dayKey) }
        #expect(draft.emptyDaysNote == "Choose exercises for the 2 empty days to go on.")
        draft.add([bench], to: draft.plan.days[4].dayKey)
        let last = try #require(draft.plan.days.last)
        #expect(draft.emptyDaysNote == "Choose exercises for \(last.name) to go on.")
        draft.add([bench], to: last.dayKey)
        #expect(draft.emptyDaysNote == nil)
    }

    @Test("a lift done as drop sets says so on its day")
    func style() {
        var curl = Prescription(
            slotKey: "a", exerciseID: "dumbbell-curl", sets: 3, reps: WireRange(min: 8, max: 12), target: .rpe)
        curl.scheme = Prescription.Scheme.drop
        curl.dropPct = 20
        #expect(SlotRow(prescription: curl).detail.contains("drop set"))
    }
}
