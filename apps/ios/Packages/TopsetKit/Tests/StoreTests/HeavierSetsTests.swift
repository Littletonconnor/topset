import Contracts
import Foundation
import SwiftData
import Testing
import Training

@testable import Store

@MainActor
@Suite("Heavier sets, offered after one past its reps")
struct HeavierSetsTests {
    let container: ModelContainer
    let log: WorkoutLog
    var book: ProgramBook { ProgramBook(context: container.mainContext) }

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        log = WorkoutLog(context: container.mainContext)
    }

    /// Four sets of 3 at 275, no RPE asked.
    private func deadlift() throws -> WorkoutExercise {
        let entry = log.add(try #require(Catalog.exercise("deadlift")), to: log.start(), for: nil)
        (entry.repsMin, entry.repsMax, entry.rpeMin, entry.rpeMax) = (3, 3, nil, nil)
        entry.targetLoadLb = 275
        while entry.orderedSets.count < 4 { log.addSet(to: entry) }
        for set in entry.orderedSets {
            log.update(set, loadLb: 275, reps: 3)
            (set.plannedLoadLb, set.plannedReps) = (275, 3)
        }
        return entry
    }

    private func done(_ set: WorkoutSet, reps: Int, rpe: Double? = nil) {
        log.update(set, loadLb: set.loadLb, reps: reps)
        log.log(set, via: .row, restSeconds: 0)
        if let rpe { log.rate(set, rpe: rpe) }
    }

    @Test(
        "275 × 5 on a 4 × 3 day offers 285 for the 3 sets left; taking it moves them, not the plan, and Undo puts them back"
    )
    func taken() throws {
        let entry = try deadlift()
        let sets = entry.orderedSets
        done(sets[0], reps: 5)
        #expect(log.adjustLoads(after: sets[0], learning: false) == nil)
        let offer = try #require(log.heavierSets(after: sets[0], learning: false))
        #expect((offer.extra, offer.loadLb, offer.sets) == (2, 285, 3))
        let change = try #require(log.take(offer))
        #expect(sets.map(\.loadLb) == [275, 285, 285, 285])
        #expect(sets.map(\.reps) == [5, 3, 3, 3])
        #expect(entry.targetLoadLb == 275)
        #expect(offer.sets == 0)
        #expect(log.take(offer) == nil)
        log.undo(change)
        #expect(sets.map(\.loadLb) == [275, 275, 275, 275])
    }

    @Test(
        "lifting on as planned ends it, and so does a weight typed on a set to come, a corrected set or a hard rating")
    func ends() throws {
        let sets = try deadlift().orderedSets
        done(sets[0], reps: 5)
        let offer = try #require(log.heavierSets(after: sets[0], learning: false))
        log.rate(sets[0], rpe: 10)
        #expect(offer.sets == 0)
        log.rate(sets[0], rpe: nil)
        #expect(offer.sets == 3)
        log.update(sets[0], loadLb: 275, reps: 3)
        #expect(offer.sets == 0)
        log.update(sets[0], loadLb: 275, reps: 5)
        log.update(sets[3], loadLb: 265, reps: 3)
        #expect(offer.sets == 0)
        log.update(sets[3], loadLb: 275, reps: 3)
        done(sets[1], reps: 3)
        #expect(offer.sets == 0)
        #expect(log.heavierSets(after: sets[1], learning: false) == nil)
    }

    @Test("nothing in a light week, on the last set, or while the lift moves its own loads")
    func never() throws {
        let entry = try deadlift()
        let sets = entry.orderedSets
        done(sets[0], reps: 5)
        #expect(log.heavierSets(after: sets[0], learning: true) == nil)
        entry.workout?.deload = true
        #expect(log.heavierSets(after: sets[0], learning: false) == nil)
        entry.workout?.deload = false
        for set in sets.dropFirst() { done(set, reps: 5) }
        #expect(log.heavierSets(after: sets[3], learning: false) == nil)
    }

    @Test("a heavier set that falls short goes back to the plan, never under it")
    func backToPlan() throws {
        let sets = try deadlift().orderedSets
        done(sets[0], reps: 5)
        log.take(try #require(log.heavierSets(after: sets[0], learning: false)))
        done(sets[1], reps: 1)
        #expect(log.adjustLoads(after: sets[1], learning: false) != nil)
        #expect(sets.map(\.loadLb) == [275, 285, 275, 275])
    }

    @Test("a percent lift stops at its next heavier week, whether the weeks ramp or are written out")
    func percentWeeks() {
        let ramping = MaxStepsTests.plan()
        #expect(ramping.nextHeavierPct(slotKey: "", after: 1, than: 75) == 80)
        #expect(ramping.nextHeavierPct(slotKey: "", after: 2, than: 80) == 85)
        // The heaviest week, then a lighter one, then a max that may have moved.
        #expect(ramping.nextHeavierPct(slotKey: "", after: 3, than: 85) == nil)
        var written = ramping
        written.ramp = false
        written.days[0].prescriptions[0].byWeek = [WeekDose(week: 1, pct: 70), WeekDose(week: 2, pct: 72.5)]
        #expect(written.nextHeavierPct(slotKey: "", after: 1, than: 70) == 72.5)
    }

    @Test("in a program, a light percent week offers more, never past next week's weight")
    func inProgram() throws {
        let monday = ProgramCalendar.nextMonday(
            after: Calendar.current.date(byAdding: .day, value: -40, to: .now) ?? .now)
        let program = book.start(MaxStepsTests.plan(), startOn: monday, at: monday)
        let day = try #require(program.current?.plan.days.first)
        let workout = log.start(day, for: nil, at: monday.addingTimeInterval(8 * 3600))
        let sets = try #require(workout.orderedExercises.first).orderedSets
        #expect(sets.map(\.loadLb) == [235, 235, 235])
        // Ten extra reps still go up 5% at most: 245, under week 2's 250.
        done(sets[0], reps: 15)
        #expect(log.heavierSets(after: sets[0], learning: true)?.loadLb == 245)
    }
}
