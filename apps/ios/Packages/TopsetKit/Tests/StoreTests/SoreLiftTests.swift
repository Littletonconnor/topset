import Contracts
import Foundation
import SwiftData
import Testing
import Training

@testable import Store

@MainActor
@Suite("A lift that hurts")
struct SoreLiftTests {
    private static let bench = "barbell-bench-press"
    private static let easier = "neutral-grip-dumbbell-bench-press"
    private static let day: TimeInterval = 86_400

    private let container: ModelContainer
    private let defaults: UserDefaults
    private let log: WorkoutLog
    private let book: ProgramBook

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        let name = "sore-\(UUID().uuidString)"
        defaults = try #require(UserDefaults(suiteName: name))
        defaults.removePersistentDomain(forName: name)
        log = WorkoutLog(context: container.mainContext, defaults: defaults)
        book = ProgramBook(context: container.mainContext)
    }

    private func answer(_ spot: SoreSpot) -> SoreAnswer {
        SoreAnswer(spot, exerciseID: Self.bench, in: container.mainContext, defaults: defaults)
    }

    /// Today's push day, with one bench set done at 185.
    private func pushDay() throws -> (Program, WorkoutExercise, WorkoutPlan) {
        let program = book.start(ProgramBookTests.plan, startOn: ProgramBookTests.thisMonday)
        let today = try #require(program.current?.plan.days.first)
        let workout = log.start(today, for: nil)
        let bench = try #require(workout.orderedExercises.first)
        let first = try #require(bench.orderedSets.first { $0.type.isWork })
        log.log(first, via: .row, restSeconds: 0)
        return (program, bench, try #require(book.plan(of: workout)))
    }

    private func lifts(_ program: Program) -> [String] {
        program.current?.plan.days.flatMap(\.prescriptions).map(\.exerciseID) ?? []
    }

    /// A finished workout with the bench alone, at whatever it opens at.
    @discardableResult
    private func trainBench(at date: Date) throws -> WorkoutExercise {
        let workout = log.start(at: date)
        let entry = log.add(try #require(Catalog.exercise(Self.bench)), to: workout, for: nil)
        for set in entry.orderedSets { log.log(set, via: .row, restSeconds: 0, at: date) }
        _ = log.finish(workout, at: date)
        return entry
    }

    @Test(
        "a sore shoulder mid-bench: the easier press takes the sets left, today and in the program, and Undo puts it back"
    )
    func hold() throws {
        let (program, bench, plan) = try pushDay()
        let left = bench.orderedSets.count { !$0.isLogged && $0.type.isWork }
        let held = log.hold(bench, answer(.shoulder), plan: plan)
        let added = try #require(held.added)
        #expect(added.exerciseID == Self.easier)
        #expect(added.orderedSets.count { $0.type.isWork } == left)
        #expect(bench.plannedSets == 1)
        #expect(lifts(program) == [Self.easier, "incline-dumbbell-bench-press"])
        let lift = try #require(SoreLift.find(Self.bench, defaults: defaults))
        #expect(lift.loadLb == 185)
        #expect(lift.isOnHold)
        book.undo(try #require(held.change))
        SoreLift.undo(Self.bench, before: nil, defaults: defaults)
        #expect(SoreLift.find(Self.bench, defaults: defaults) == nil)
        #expect(lifts(program) == [Self.bench, "incline-dumbbell-bench-press"])
    }

    @Test("Today asks after a week, and again a week after No")
    func asks() throws {
        let (_, bench, plan) = try pushDay()
        let now = Date.now
        log.hold(bench, answer(.shoulder), plan: plan, at: now)
        #expect(SoreLift.due(defaults, at: now.addingTimeInterval(6 * Self.day)) == nil)
        let due = try #require(SoreLift.due(defaults, at: now.addingTimeInterval(7 * Self.day)))
        #expect(SoreText.question(due) == "Shoulder feeling better?")
        #expect(SoreText.wayBack(due) == "Your way back to 185 lb")
        SoreLift.notYet(due.id, defaults: defaults, at: now.addingTimeInterval(7 * Self.day))
        #expect(SoreLift.due(defaults, at: now.addingTimeInterval(13 * Self.day)) == nil)
        #expect(SoreLift.due(defaults, at: now.addingTimeInterval(14 * Self.day)) != nil)
    }

    @Test("brought back, the lift is in the program again and climbs a step each workout to where it stopped")
    func wayBack() throws {
        let (program, bench, plan) = try pushDay()
        let now = Date.now
        log.hold(bench, answer(.shoulder), plan: plan, at: now)
        _ = log.finish(try #require(log.activeWorkout()), at: now)
        book.bringBack(Self.bench, defaults: defaults, at: now.addingTimeInterval(7 * Self.day))
        #expect(lifts(program) == [Self.bench, "incline-dumbbell-bench-press"])
        #expect(SoreLift.due(defaults, at: now.addingTimeInterval(8 * Self.day)) == nil)
        var opened: [Double?] = []
        for turn in 1...4 {
            opened.append(try trainBench(at: now.addingTimeInterval((7 + Double(turn) * 3) * Self.day)).targetLoadLb)
        }
        #expect(opened == [110, 135, 165, 185])
        let exercise = try #require(Catalog.exercise(Self.bench))
        let after = SoreLift.step(
            exercise, gym: WeightUnit.pounds.standardGym, in: log,
            on: now.addingTimeInterval(30 * Self.day))
        #expect(after == nil)
    }

    @Test("a sore muscle stops for today, keeps its place in the program and starts lighter next time")
    func muscle() throws {
        let (program, bench, plan) = try pushDay()
        let now = Date.now
        let chest = answer(.muscle)
        #expect(chest.easier == nil)
        let exercise = try #require(Catalog.exercise(Self.bench))
        #expect(SoreText.warning(chest, exercise: exercise).contains("short of breath"))
        let held = log.hold(bench, chest, plan: plan, at: now)
        #expect(held.added == nil)
        #expect(bench.plannedSets == 1)
        #expect(lifts(program) == [Self.bench, "incline-dumbbell-bench-press"])
        let step = SoreLift.step(
            exercise, gym: WeightUnit.pounds.standardGym, in: log,
            on: now.addingTimeInterval(3 * Self.day))
        #expect(step?.loadLb == 110)
    }

    @Test("hurting again asks after two weeks, says to see someone, and still climbs to where it first stopped")
    func again() throws {
        let (_, bench, plan) = try pushDay()
        let now = Date.now
        log.hold(bench, answer(.shoulder), plan: plan, at: now)
        _ = log.finish(try #require(log.activeWorkout()), at: now)
        let back = now.addingTimeInterval(7 * Self.day)
        book.bringBack(Self.bench, defaults: defaults, at: back)
        let next = log.add(
            try #require(Catalog.exercise(Self.bench)), to: log.start(at: back.addingTimeInterval(60)), for: nil)
        #expect(next.targetLoadLb == 110)
        let second = answer(.shoulder)
        #expect(second.isAgain)
        let exercise = try #require(Catalog.exercise(Self.bench))
        #expect(SoreText.warning(second, exercise: exercise).contains("physical therapist"))
        log.hold(next, second, plan: nil, at: back)
        let lift = try #require(SoreLift.find(Self.bench, defaults: defaults))
        #expect(lift.times == 2)
        var first = lift
        first.times = 1
        SoreLift.undo(Self.bench, before: first, defaults: defaults)
        #expect(SoreLift.find(Self.bench, defaults: defaults)?.times == 1)
        lift.save(defaults, at: back)
        #expect(lift.loadLb == 185)
        #expect(SoreLift.due(defaults, at: back.addingTimeInterval(13 * Self.day)) == nil)
        #expect(SoreLift.due(defaults, at: back.addingTimeInterval(14 * Self.day)) != nil)
    }

    @Test("a lift with no weight to take off comes back with fewer reps, and says so")
    func fewerReps() throws {
        let pullUp = try #require(Catalog.exercise("pull-up"))
        let now = Date.now
        SoreLift(id: pullUp.id, spot: .elbow, askAt: now, backAt: now).save(defaults, at: now)
        let entry = log.add(pullUp, to: log.start(at: now.addingTimeInterval(60)), for: nil)
        #expect(entry.targetReason == "Easing back in with fewer reps.")
        let plain = WorkoutLog(context: container.mainContext, defaults: try #require(UserDefaults(suiteName: "none")))
        let usual = plain.add(pullUp, to: plain.start(at: now.addingTimeInterval(120)), for: nil)
        let reps = try #require(entry.orderedSets.first?.reps)
        #expect(reps < (usual.orderedSets.first?.reps ?? 0))
    }
}
