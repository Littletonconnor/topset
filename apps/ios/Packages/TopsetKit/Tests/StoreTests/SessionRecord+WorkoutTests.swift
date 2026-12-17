import Contracts
import Foundation
import SwiftData
import Testing

@testable import Store

@MainActor
@Suite("Session record from a workout")
struct SessionRecordWorkoutTests {
    @Test("only logged sets reach the server")
    func loggedOnly() throws {
        let container = try TopsetStore.makeContainer(inMemory: true)
        let log = WorkoutLog(context: container.mainContext)
        let workout = log.start()
        let entry = log.add(try #require(Catalog.exercise("barbell-bench-press")), to: workout, for: nil)
        let first = try #require(entry.orderedSets.first)
        log.update(first, loadLb: 185, reps: 8)
        log.log(first, via: .row, restSeconds: 0)
        let record = try #require(SessionRecord(workout: workout, athleteID: AthleteID()))
        #expect(record.exercises.count == 1)
        #expect(record.exercises.first?.sets.count == 1)
        #expect(record.exercises.first?.sets.first?.loadLb == 185)
        #expect(record.status == .inProgress)
    }

    @Test("whatever the phone holds fits the server's limits, so no workout is refused and lost")
    func fitsLimits() throws {
        let container = try TopsetStore.makeContainer(inMemory: true)
        let log = WorkoutLog(context: container.mainContext)
        let workout = log.start(name: "  " + String(repeating: "Heavy lower day ", count: 5))
        let entry = log.add(try #require(Catalog.exercise("barbell-bench-press")), to: workout, for: nil)
        let first = try #require(entry.orderedSets.first)
        log.update(first, loadLb: 2500, reps: 150)
        first.durationS = 0.4
        first.distanceM = -3
        log.log(first, via: .row, restSeconds: 0)
        log.saveNote(String(repeating: "💪 grind ", count: 200), on: entry)
        log.saveNote(String(repeating: "Felt good. ", count: 200), on: workout)
        let record = try #require(SessionRecord(workout: workout, athleteID: AthleteID()))
        #expect(record.name.utf16.count <= SessionLimits.nameLength)
        #expect(record.name == "Heavy lower day Heavy lower day Heavy lo")
        #expect((record.note?.utf16.count ?? 0) <= SessionLimits.noteLength)
        let exercise = try #require(record.exercises.first)
        let note = try #require(exercise.note)
        #expect(note.utf16.count <= SessionLimits.exerciseNoteLength)
        #expect(note.hasPrefix("💪 grind"))
        let set = try #require(exercise.sets.first)
        #expect(set.loadLb == SessionLimits.maxLoadLb)
        #expect(set.durationS == nil)
        #expect(set.distanceM == nil)
    }

    @Test("reps over the server's ceiling are sent at the ceiling")
    func fitsReps() throws {
        #expect(SessionLimits.fitted(reps: 150) == 100)
        #expect(SessionLimits.fitted(reps: -1) == 0)
        #expect(SessionLimits.fitted(durationS: 12.6) == 13)
        #expect(SessionLimits.fitted(loadLb: .infinity) == nil)
        #expect(SessionLimits.fitted("   ", to: 10) == nil)
        #expect(SessionLimits.fitted("💪💪💪", to: 5) == "💪💪")
        #expect(SessionRecord.fitted(name: " ") == "Workout")
    }

    @Test("a program day names its program, version, day, week and each lift's slot")
    func programDay() throws {
        let container = try TopsetStore.makeContainer(inMemory: true)
        let book = ProgramBook(context: container.mainContext)
        let program = book.start(ProgramBookTests.plan, startOn: .now)
        let day = try #require(program.current?.plan.days.first)
        let log = WorkoutLog(context: container.mainContext)
        let workout = log.start(day, for: nil)
        let first = try #require(workout.orderedExercises.first?.orderedSets.first)
        log.update(first, loadLb: 185, reps: 8)
        log.log(first, via: .row, restSeconds: 0)
        let record = try #require(SessionRecord(workout: workout, athleteID: AthleteID(), program: program))
        #expect(record.programId == program.id)
        #expect(record.versionId == program.current?.id)
        #expect(record.dayKey == "push-a")
        #expect(record.week == 1)
        #expect(record.exercises.map(\.slotKey) == ["push-a.1"])
        let plain = try #require(SessionRecord(workout: workout, athleteID: AthleteID()))
        #expect(plain.programId == nil)
        #expect(plain.exercises.first?.slotKey == nil)
    }

    @Test("keys the server can't take are never sent")
    func keys() {
        #expect(SessionLimits.isKey("upper-a"))
        #expect(!SessionLimits.isKey("Upper A"))
        #expect(!SessionLimits.isKey(""))
        #expect(SessionLimits.isSlotKey("upper-a.12"))
        #expect(!SessionLimits.isSlotKey("upper-a.123"))
        #expect(!SessionLimits.isSlotKey("upper-a"))
    }
}
