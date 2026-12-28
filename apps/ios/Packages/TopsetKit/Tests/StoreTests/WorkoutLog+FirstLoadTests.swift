import Contracts
import Foundation
import SwiftData
import Testing
import Training

@testable import Store

@MainActor
@Suite("A lift's first load")
struct WorkoutLogFirstLoadTests {
    let container: ModelContainer
    let log: WorkoutLog

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        log = WorkoutLog(context: container.mainContext)
    }

    private static let day = ProgramDay(
        dayKey: "full", name: "Full Body", weekday: .mon,
        prescriptions: [
            Prescription(
                slotKey: "full.1", exerciseID: "barbell-bench-press", sets: 3, reps: WireRange(min: 6, max: 10),
                target: .rpe, rpe: WireRange(min: 7, max: 7))
        ])

    private func lifter(_ experience: Experience, bodyweightLb: Double?) {
        let athlete = Athlete(
            displayName: "", email: nil, appleUserID: nil, signIn: .email, goal: .muscle, experience: experience)
        athlete.bodyweightLb = bodyweightLb
        container.mainContext.insert(athlete)
    }

    @Test("a new lifter's first workout opens with a light weight on every set, and says why")
    func newLifter() throws {
        lifter(.new, bodyweightLb: 170)
        let bench = try #require(log.start(Self.day, for: nil).orderedExercises.first)
        let load = try #require(bench.targetLoadLb)
        #expect(load >= 45)
        #expect(load < 170)
        #expect(bench.orderedSets.allSatisfy { $0.loadLb == load })
        #expect(bench.targetReason == "Light on purpose. It moves up as you log.")
    }

    @Test("with no body weight to go by, a new lifter starts at the empty bar")
    func noBodyweight() throws {
        lifter(.new, bodyweightLb: nil)
        let bench = try #require(log.start(Self.day, for: nil).orderedExercises.first)
        #expect(bench.targetLoadLb == 45)
    }

    @Test("a trained lifter with nothing to guess from picks their own first weight")
    func trained() throws {
        lifter(.advanced, bodyweightLb: nil)
        let bench = try #require(log.start(Self.day, for: nil).orderedExercises.first)
        #expect(bench.targetLoadLb == nil)
        #expect(bench.targetReason == nil)
    }

    @Test("lifts opened together, whose guesses share their reads, open at the weights each has alone")
    func readTogether() throws {
        lifter(.intermediate, bodyweightLb: 170)
        let squat = try #require(Catalog.exercise("back-squat"))
        let past = log.start(name: "Legs", at: .now.addingTimeInterval(-3 * 86_400))
        let entry = log.add(squat, to: past, for: nil)
        for set in entry.orderedSets {
            log.update(set, loadLb: 225, reps: 5)
            log.log(set, via: .row, restSeconds: 0)
            log.rate(set, rpe: 9)
        }
        past.status = .completed
        let lifts = ["barbell-bench-press", "incline-barbell-bench-press", "deadlift"]
        let days = lifts.map { id in
            ProgramDay(
                dayKey: id, name: id, weekday: .mon,
                prescriptions: [
                    Prescription(
                        slotKey: id, exerciseID: id, sets: 3, reps: WireRange(min: 6, max: 10), target: .rpe,
                        rpe: WireRange(min: 7, max: 7))
                ])
        }
        let book = ProgramBook(context: container.mainContext)
        let program = book.start(
            ProgramSpec(name: "Starter", goal: "muscle", weeks: 6, days: days),
            startOn: ProgramBookTests.thisMonday)
        let together = book.readingOnce().opening(days, in: program, week: 1)
        for day in days {
            let load = together[day.dayKey]?.day.prescriptions.first?.target.loadLb
            #expect(load != nil)
            #expect(
                load == book.opening([day], in: program, week: 1)[day.dayKey]?.day.prescriptions.first?.target.loadLb)
        }
    }

    @Test("Today, the program and the workout open a first lift at the same weight")
    func sameEverywhere() throws {
        lifter(.new, bodyweightLb: 170)
        let book = ProgramBook(context: container.mainContext)
        let spec = ProgramSpec(name: "Starter", goal: "muscle", weeks: 6, days: [Self.day])
        let program = book.start(spec, startOn: ProgramBookTests.thisMonday)
        let day = try #require(program.current?.plan.days.first)
        let shown = book.opening(day, in: program).day.prescriptions.first?.target.loadLb
        #expect(shown != nil)
        #expect(log.start(day, for: nil).orderedExercises.first?.targetLoadLb == shown)
    }

    @Test("a lift counted in reps alone gets no weight")
    func bodyweightLift() throws {
        lifter(.new, bodyweightLb: 170)
        let entry = log.add(try #require(Catalog.exercise("push-up")), to: log.start(), for: nil)
        #expect(entry.targetLoadLb == nil)
    }

    @Test("what was read ahead is never read again, so starting a workout reads nothing once its rows are waiting")
    func readsAhead() throws {
        lifter(.intermediate, bodyweightLb: 180)
        let context = container.mainContext
        let earlier = log.start(at: .now.addingTimeInterval(-3 * 86_400))
        let entry = log.add(try #require(Catalog.exercise("back-squat")), to: earlier, for: nil)
        for set in entry.orderedSets {
            log.update(set, loadLb: 225, reps: 8)
            log.log(set, via: .row, restSeconds: 0, at: earlier.startedAt)
        }
        _ = log.finish(earlier, at: earlier.startedAt.addingTimeInterval(3_600))

        let now = Date.now
        let reading = log.readingOnce()
        // The bench has no history, so its first guess comes from the squat.
        reading.readAhead(
            of: ["back-squat", "barbell-bench-press"], calibrating: { _, stats in stats == nil }, before: now)
        let load = reading.firstLoad(
            try #require(Catalog.exercise("barbell-bench-press")), target: (8, 8), gym: .standard, on: now)
        // With nothing left to find, only what was read ahead can answer.
        try context.delete(model: Workout.self)
        try context.delete(model: ExerciseStats.self)
        try context.delete(model: Athlete.self)
        #expect(reading.stats(of: "back-squat") != nil)
        #expect(reading.stats(of: "barbell-bench-press") == nil)
        #expect(reading.lifter != nil)
        #expect(reading.recentExposures(of: "back-squat", before: now).count == 1)
        #expect(load != nil)
        #expect(
            reading.firstLoad(
                try #require(Catalog.exercise("barbell-bench-press")), target: (8, 8), gym: .standard, on: now) == load)
    }
}
