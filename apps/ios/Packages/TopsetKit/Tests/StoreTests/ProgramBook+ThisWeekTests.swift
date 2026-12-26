import Contracts
import Foundation
import Store
import SwiftData
import Testing
import Training

extension ProgramBookTests {
    @Test("This week only writes an override and a change-log line, not a version")
    func thisWeek() throws {
        let program = book.start(Self.plan, startOn: Self.thisMonday)
        let day = try #require(program.current?.plan.days.first)
        let override = try #require(book.changeThisWeek([.skipExercise(slotKey: "push-a.2")], day: day, in: program))
        #expect(override.week == 1)
        #expect(program.current?.number == 1)
        let entry = try #require(try changes().first { $0.action == .overrideAdded })
        #expect(entry.overrideID == override.id)
        #expect(entry.detail == "Skipped Incline Dumbbell Bench Press")
        #expect(book.thisWeek(day, in: program).slots.count == 1)
        let queued = try container.mainContext.fetch(FetchDescriptor<OutboxEntry>())
        #expect(queued.map(\.key) == ["put_program:\(program.id)"])
    }

    @Test("undoing This week only puts the day back and queues the upload")
    func undoThisWeek() throws {
        let program = book.start(Self.plan, startOn: Self.thisMonday)
        let day = try #require(program.current?.plan.days.first)
        let override = try #require(
            book.changeThisWeek([.changeSets(slotKey: "push-a.1", delta: -1)], day: day, in: program))
        override.sentAt = .now
        let entry = try #require(try changes().first { $0.action == .overrideAdded })
        book.undo(entry)
        #expect(override.deletedAt != nil)
        #expect(override.sentAt == nil)
        #expect(book.thisWeek(day, in: program).slots.first?.prescription.sets == 3)
        #expect(!entry.isUndoable)
    }

    @Test("a planned deload week runs every slot 10% lighter and a set shorter, marked as a deload")
    func deloadWeek() throws {
        let start = try #require(Calendar.current.date(byAdding: .day, value: -35, to: Self.thisMonday))
        let program = book.start(Self.plan, startOn: start)
        let day = try #require(program.current?.plan.days.first)
        let plan = book.thisWeek(day, in: program)
        #expect(plan.deload)
        #expect(plan.slots.map(\.loadPct) == [-10, -10])
        #expect(plan.slots.map(\.prescription.sets) == [2, 2])
        #expect(
            WorkoutLog.deloadReason(PlanDeload(weeks: [6]), effort: .rpe)
                == "Deload week: lighter weights, 1 set fewer. Stop at RPE 6.")
        #expect(
            WorkoutLog.deloadReason(PlanDeload(weeks: [6]), effort: .repsLeft)
                == "Deload week: lighter weights, 1 set fewer. Stop with 4 or more reps left.")
    }

    @Test("a week that isn't a deload runs as written")
    func notDeloadWeek() throws {
        let program = book.start(Self.plan, startOn: Self.thisMonday)
        let day = try #require(program.current?.plan.days.first)
        #expect(!book.thisWeek(day, in: program).deload)
    }

    @Test("a program that hasn't started takes no week changes")
    func notStarted() throws {
        let program = book.start(Self.plan, startOn: .now.addingTimeInterval(14 * 86_400))
        let day = try #require(program.current?.plan.days.first)
        #expect(book.changeThisWeek([.skipExercise(slotKey: "push-a.1")], day: day, in: program) == nil)
    }
}

extension ProgramBookTests {
    @Test("a day finds the line that added its override, and loses it once undone")
    func entryForOverride() throws {
        let program = book.start(Self.plan, startOn: Self.thisMonday)
        let day = try #require(program.current?.plan.days.first)
        let override = try #require(book.changeThisWeek([.skipDay], day: day, in: program))
        let entry = try #require(book.entry(adding: override))
        #expect(entry.action == .overrideAdded)
        book.undo(entry)
        #expect(book.entry(adding: override) == nil)
    }
}
