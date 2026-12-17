import Contracts
import Testing
import Training

@testable import Store

@Suite("Plan review")
struct PlanReviewTests {
    let plan = PlanFixtures.plan
    let input: (String) -> ExerciseInput? = { Catalog.exercise($0)?.input }

    @Test("one added exercise is the title, with its day, sets and volume")
    func added() throws {
        var next = plan
        next.days[0].prescriptions.append(PlanFixtures.slot("push-a.4", "t-bar-row"))
        let review = PlanReview(from: plan, to: next, exercise: input)
        #expect(review.changeCount == 1)
        #expect(review.title == "Add T-Bar Row on Push A day")
        let day = try #require(review.days.first)
        #expect(day.title == "Wednesday · Push A")
        #expect(day.unchanged == 3)
        #expect(day.changes.map(\.kind) == [.added])
        #expect(review.setsAfter - review.setsBefore == 3)
        #expect(review.exercisesAfter - review.exercisesBefore == 1)
        #expect(review.volume.contains { $0.group == .back && $0.before < $0.after })
    }

    @Test("a new program lists every muscle, a missed one at 0; an edit lists only the ones that moved")
    func everyMuscle() {
        let fresh = PlanReview(from: nil, to: plan, exercise: input)
        #expect(fresh.volume.map(\.group) == MuscleGroup.allCases)
        #expect(fresh.volume.contains { $0.after == 0 })
        let unchanged = PlanReview(from: plan, to: plan, exercise: input)
        #expect(unchanged.volume.isEmpty)
    }

    @Test("swaps, changes and removals each count, and several make a counted title")
    func several() throws {
        let next = try plan.applying([
            .updatePrescription(slotKey: "push-a.1", set: PrescriptionPatch(sets: 4)),
            .swapExercise(slotKey: "push-a.2", exerciseID: "low-incline-dumbbell-bench-press", with: nil),
            .removeExercise(slotKey: "push-a.3"),
        ])
        let review = PlanReview(from: plan, to: next, exercise: input)
        let kinds = try #require(review.days.first).changes.map(\.kind)
        #expect(kinds == [.changed, .swapped, .removed])
        #expect(review.title == "3 changes")
        let swap = try #require(review.days.first?.changes[1])
        #expect(swap.replacedExerciseID == "incline-dumbbell-bench-press")
    }

    @Test("length and deload are program lines")
    func lines() {
        var next = plan
        next.weeks = 6
        next.deload = PlanDeload(weeks: [4])
        let review = PlanReview(from: plan, to: next, exercise: input)
        #expect(review.program.map(\.label) == ["Length", "Deload"])
        #expect(review.days.isEmpty)
        #expect(review.title == "2 changes")
    }

    @Test("one program change is a plain sentence, never a label and its value")
    func lineTitles() {
        func title(from base: ProgramSpec? = nil, _ change: (inout ProgramSpec) -> Void) -> String {
            let from = base ?? plan
            var next = from
            change(&next)
            return PlanReview(from: from, to: next, exercise: input).title
        }
        #expect(title { $0.weeks = 6 } == "Make it 6 weeks")
        #expect(title { $0.deload = PlanDeload(weeks: [4]) } == "Deload in week 4")
        #expect(title { $0.deload = nil } == "Drop the deload")
        #expect(title { $0.schedule = .anyDays } == "Train any \(plan.days.count) days a week")
        // A one-day program switching to any days: one change, not a day removed too.
        var oneDay = plan
        oneDay.days = [plan.days[0]]
        #expect(title(from: oneDay) { $0.schedule = .anyDays } == "Train any day, once a week")
    }

    @Test("a muscle pushed past its range is worth a look; one already past it is not")
    func warnings() {
        var heavy = plan
        heavy.days[0].prescriptions = (1...8).map { PlanFixtures.slot("push-a.\($0)", "barbell-bench-press") }
        let review = PlanReview(from: plan, to: heavy, exercise: input)
        #expect(review.warnings.contains { $0.title.hasPrefix("Chest goes to") })
        var heavier = heavy
        heavier.days[0].prescriptions.removeLast()
        let calmer = PlanReview(from: heavy, to: heavier, exercise: input)
        #expect(calmer.warnings.isEmpty)
        #expect(calmer.alreadyOver().contains { $0.group == .chest })
    }

    @Test("an edited draft tags each change with whoever made it")
    func authors() throws {
        let drafted = try plan.applying([.removeExercise(slotKey: "push-a.3")])
        var edited = drafted
        edited.days[0].prescriptions[0].sets = 5
        let review = PlanReview(from: plan, to: edited, drafted: drafted, exercise: input)
        let changes = try #require(review.days.first).changes
        #expect(changes.first { $0.slotKey == "push-a.1" }?.author == .you)
        #expect(changes.first { $0.slotKey == "push-a.3" }?.author == .drafter)
    }

    @Test("details read sets × reps @ RPE, load and rest")
    func detail() {
        var rpe = PlanFixtures.slot("x.1", "t-bar-row")
        rpe.target = .rpe
        #expect(PlanReview.detail(rpe) == "3 × 6–8 @ 8 · 2:00 rest")
        #expect(PlanReview.detail(PlanFixtures.slot("x.2", "back-squat", load: 245)) == "3 × 6–8 · 245 lb · 2:00 rest")
    }
}
