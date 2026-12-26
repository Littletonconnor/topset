import Contracts
import Foundation
import Store
import SwiftData
import Testing
import Training

extension ProgramBookTests {
    private static let curl = "machine-preacher-curl"

    /// A curl last done for 25 × 8 @ 9 at `reps`, holding at 25.
    private func curled(at reps: Bounds) {
        let stats = ExerciseStats(exerciseID: Self.curl, name: "", performedAt: .now)
        stats.nextLoadLb = 25
        stats.nextRepsMin = reps.min
        stats.nextRepsMax = reps.max
        stats.because = "Hit 8, 8, 8."
        stats.lastSets = Array(repeating: SetInput(type: .working, loadLb: 25, reps: 8, rpe: 9), count: 3)
        container.mainContext.insert(stats)
    }

    /// The day with the curl in it at 10–14 @ 8–9.
    private func curlDay() throws -> (Program, ProgramDay) {
        var plan = Self.plan
        plan.days[0].prescriptions[0].exerciseID = Self.curl
        plan.days[0].prescriptions[0].reps = WireRange(min: 10, max: 14)
        plan.days[0].prescriptions[0].rpe = WireRange(min: 8, max: 9)
        plan.days[0].prescriptions[0].target = .rpe
        let program = book.start(plan, startOn: Self.thisMonday)
        return (program, try #require(program.current?.plan.days.first))
    }

    @Test("a lift last done for fewer reps opens lighter, inside today's range, and says why")
    func opensInsideNewRange() throws {
        curled(at: Bounds(min: 6, max: 8))
        let (program, day) = try curlDay()
        #expect(book.opening(day, in: program).day.prescriptions.first?.target == .load(lb: 20))
        let workout = WorkoutLog(context: container.mainContext).start(day, for: nil)
        let lift = try #require(workout.orderedExercises.first)
        #expect(lift.orderedSets.allSatisfy { $0.loadLb == 20 && (10...14).contains($0.reps ?? 0) })
        #expect(lift.targetReason == "Set for 10\u{2013}14 reps, from your 25 × 8 last time.")
    }

    @Test("a small lift opens with set 1 a step heavier and the rest where they were")
    func firstSetHeavier() throws {
        curled(at: Bounds(min: 10, max: 14))
        let stats = try #require(ExerciseStatsQuery.stats(for: Self.curl, in: container.mainContext))
        stats.nextClimb = Climb(firstSets: FirstSets(sets: 1, loadLb: 30, reps: Bounds(min: 6, max: 10)))
        let (_, day) = try curlDay()
        let workout = WorkoutLog(context: container.mainContext).start(day, for: nil)
        let lift = try #require(workout.orderedExercises.first)
        #expect(lift.orderedSets.first?.loadLb == 30 && lift.orderedSets.first?.reps == 6)
        #expect(lift.orderedSets.dropFirst().allSatisfy { $0.loadLb == 25 && $0.reps == 10 })
        #expect(lift.targetLoadLb == 25)
    }

    @Test("another rep range today drops the heavier first set with the rest of the old target")
    func newRangeDropsTheClimb() throws {
        curled(at: Bounds(min: 6, max: 8))
        let stats = try #require(ExerciseStatsQuery.stats(for: Self.curl, in: container.mainContext))
        stats.nextClimb = Climb(firstSets: FirstSets(sets: 1, loadLb: 30, reps: Bounds(min: 4, max: 6)))
        let (_, day) = try curlDay()
        let workout = WorkoutLog(context: container.mainContext).start(day, for: nil)
        #expect(workout.orderedExercises.first?.orderedSets.allSatisfy { $0.loadLb == 20 } == true)
    }

    @Test("a lift that fell short of the same range keeps its weight and aims for the bottom of it")
    func aimsForTheRange() throws {
        curled(at: Bounds(min: 10, max: 14))
        let (_, day) = try curlDay()
        let workout = WorkoutLog(context: container.mainContext).start(day, for: nil)
        let lift = try #require(workout.orderedExercises.first)
        #expect(lift.orderedSets.allSatisfy { $0.loadLb == 25 && $0.reps == 10 })
    }

    @Test("a lift that went past the same range last time fills in the top of it, on every set")
    func stopsAtTheTop() throws {
        curled(at: Bounds(min: 4, max: 6))
        var plan = Self.plan
        plan.days[0].prescriptions[0].exerciseID = Self.curl
        plan.days[0].prescriptions[0].reps = WireRange(min: 4, max: 6)
        plan.days[0].prescriptions[0].target = .rpe
        let program = book.start(plan, startOn: Self.thisMonday)
        let day = try #require(program.current?.plan.days.first)
        let log = WorkoutLog(context: container.mainContext)
        let lift = try #require(log.start(day, for: nil).orderedExercises.first)
        #expect(lift.orderedSets.allSatisfy { $0.loadLb == 25 && $0.reps == 6 })
        log.addSet(to: lift)
        #expect(lift.orderedSets.last?.reps == 6)
    }

    @Test("a lift swapped in today keeps the program's reps and effort, at a weight that fits them")
    func swapKeepsTheRange() throws {
        curled(at: Bounds(min: 6, max: 8))
        var plan = Self.plan
        plan.days[0].prescriptions[1].reps = WireRange(min: 10, max: 14)
        let program = book.start(plan, startOn: Self.thisMonday)
        let day = try #require(program.current?.plan.days.first)
        let log = WorkoutLog(context: container.mainContext)
        let old = try #require(log.start(day, for: nil).orderedExercises.last)
        let sets = old.orderedSets.count
        let rpe = old.rpeRange
        let curl = try #require(Catalog.exercise(Self.curl))
        let added = try #require(log.swap(old, for: curl, athlete: nil))
        #expect(added.repRange == Bounds(min: 10, max: 14))
        #expect(added.rpeRange == rpe)
        #expect(added.orderedSets.count == sets)
        #expect(added.orderedSets.allSatisfy { $0.loadLb == 20 && (10...14).contains($0.reps ?? 0) })
    }
}
