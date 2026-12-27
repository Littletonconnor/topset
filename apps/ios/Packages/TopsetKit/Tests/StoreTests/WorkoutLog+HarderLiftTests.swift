import Contracts
import Foundation
import Store
import SwiftData
import Testing
import Training

extension ProgramBookTests {
    private static let because = "Overhead Press is harder and you did 115 × 7. Start at 115."

    /// A lift last done yesterday for 4 sets of `reps` @ 8 at `load`, holding there.
    private func did(_ id: String, _ load: Double, _ reps: Int) {
        let stats = ExerciseStats(exerciseID: id, name: "", performedAt: .now.addingTimeInterval(-86_400))
        stats.nextLoadLb = load
        stats.nextRepsMin = 4
        stats.nextRepsMax = 6
        stats.decision = .hold
        stats.because = "Same again."
        stats.lastSets = Array(repeating: SetInput(type: .working, loadLb: load, reps: reps, rpe: 8), count: 4)
        container.mainContext.insert(stats)
    }

    /// A program whose first day opens with push press at 4–6 @ 7–8.
    private func pushPressDay() throws -> (Program, ProgramDay) {
        var plan = Self.plan
        plan.days[0].prescriptions[0].exerciseID = "push-press"
        plan.days[0].prescriptions[0].reps = WireRange(min: 4, max: 6)
        plan.days[0].prescriptions[0].rpe = WireRange(min: 7, max: 8)
        plan.days[0].prescriptions[0].target = .rpe
        let program = book.start(plan, startOn: Self.thisMonday)
        return (program, try #require(program.current?.plan.days.first))
    }

    @Test("push press opens no lighter than overhead press, the same on Today, its page and in the workout")
    func opensFromHarderLift() throws {
        did("push-press", 100, 6)
        did("overhead-press", 115, 7)
        let (program, day) = try pushPressDay()
        let opened = book.opening(day, in: program)
        let slot = try #require(opened.day.prescriptions.first)
        #expect(slot.target == .load(lb: 115))
        #expect(opened.fromHarder == [slot.slotKey: "From your Overhead Press, 115 × 7"])
        let next = try #require(book.opens("push-press"))
        #expect(next.loadLb == 115 && next.because == Self.because)
        let lift = try #require(WorkoutLog(context: container.mainContext).start(day, for: nil).orderedExercises.first)
        #expect(lift.orderedSets.allSatisfy { $0.loadLb == 115 && $0.reps == 4 })
        #expect(lift.targetReason == Self.because)
    }

    @Test("a lift opened at that weight before goes by its own sets, even when the lifter went lighter")
    func triedHarderLift() throws {
        did("push-press", 100, 6)
        did("overhead-press", 115, 7)
        let (program, day) = try pushPressDay()
        let past = WorkoutLog(context: container.mainContext).start(day, for: nil, at: .now.addingTimeInterval(-86_400))
        for set in past.orderedExercises.first?.orderedSets ?? [] {
            set.loadLb = 100
            set.completedAt = past.startedAt
        }
        past.status = .completed
        #expect(book.opening(day, in: program).day.prescriptions.first?.target == .load(lb: 100))
        #expect(book.opening(day, in: program).fromHarder.isEmpty)
    }

    @Test("a weight the program names stays, and so does a lighter week's")
    func plannedWeightStays() throws {
        did("overhead-press", 115, 7)
        var (program, day) = try pushPressDay()
        day.prescriptions[0].target = .load(lb: 95)
        #expect(book.opening(day, in: program).day.prescriptions.first?.target == .load(lb: 95))
        did("push-press", 100, 6)
        day.prescriptions[0].target = .rpe
        book.changeThisWeek([.scaleLoad(slotKey: nil, pct: -10)], day: day, in: program)
        #expect(book.opening(day, in: program).day.prescriptions.first?.target == .load(lb: 90))
        program = book.start(Self.plan, startOn: Self.thisMonday)
        #expect(book.opens("overhead-press") == nil)
    }

    @Test("with no program, a lift added to a workout and its page start from the harder lift too")
    func addsFromHarderLift() throws {
        did("push-press", 100, 6)
        did("overhead-press", 115, 7)
        #expect(book.opens("push-press")?.loadLb == 115)
        let log = WorkoutLog(context: container.mainContext)
        let entry = log.add(try #require(Catalog.exercise("push-press")), to: log.start(), for: nil)
        #expect(entry.targetLoadLb == 115)
        #expect(entry.targetReason == Self.because)
        #expect(entry.orderedSets.allSatisfy { $0.loadLb == 115 })
    }
}
