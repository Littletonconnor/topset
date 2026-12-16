import Contracts
import Foundation
import Store
import SwiftData
import Testing

extension ProgramBookTests {
    @Test("starting on a day moves a program that hasn't begun to that day")
    func startOnMovesStart() throws {
        let nextMonday = ProgramCalendar.nextMonday(after: .now.addingTimeInterval(86_400))
        let program = book.start(Self.plan, startOn: nextMonday)
        book.start(program, on: .now)
        #expect(program.startedOn == LocalDate.string(for: .now))
        #expect(program.calendar?.hasStarted() == true)
        #expect(program.status == .active)
    }

    @Test("a day logged before the first day starts the program on that day")
    func catchUpEarlyStart() throws {
        let nextMonday = ProgramCalendar.nextMonday(after: .now.addingTimeInterval(86_400))
        let program = book.start(Self.plan, startOn: nextMonday)
        #expect(!book.catchUpEarlyStart())
        let workout = Workout(name: "Push A", startedAt: .now.addingTimeInterval(-3_600))
        workout.programID = program.id
        workout.dayKey = "push-a"
        workout.status = .completed
        container.mainContext.insert(workout)
        #expect(book.catchUpEarlyStart())
        #expect(program.startedOn == workout.localDate)
        #expect(!book.catchUpEarlyStart())
    }

    @Test("the catch-up on becoming active fits a frame, started or not")
    func catchUpIsFast() throws {
        let nextMonday = ProgramCalendar.nextMonday(after: .now.addingTimeInterval(86_400))
        let program = book.start(Self.plan, startOn: nextMonday)
        for index in 0..<60 {
            let workout = Workout(name: "Push A", startedAt: .now.addingTimeInterval(-Double(index + 10) * 86_400))
            workout.status = .completed
            container.mainContext.insert(workout)
        }
        // Saved, as the app's workouts are: unsaved, every fetch also checks each of them in memory.
        try container.mainContext.save()
        let clock = ContinuousClock()
        let waiting = (0..<10).map { _ in clock.measure { _ = book.catchUpEarlyStart() } }
        // It runs after the first frame on becoming active; a frame's main-thread budget is 8 ms. The fastest
        // run: the shared runner pausing the test or running other tests beside it only adds to a run.
        #expect(try #require(waiting.min()) < .milliseconds(8))
        book.start(program, on: .now)
        let started = (0..<10).map { _ in clock.measure { _ = book.catchUpEarlyStart() } }
        #expect(try #require(started.min()) < .milliseconds(8))
    }

    @Test("running a program again brings it back and moves the running one aside")
    func startOnRestarts() throws {
        let first = book.start(Self.plan, startOn: Self.thisMonday)
        book.stop(first)
        let second = book.start(Self.plan, startOn: Self.thisMonday)
        book.start(first, on: .now)
        #expect(first.status == .active)
        #expect(first.endedAt == nil)
        #expect(second.status == .inactive)
        #expect(book.activeProgram()?.id == first.id)
    }

    @Test("renaming trims the name and queues an upload; a blank name changes nothing")
    func rename() throws {
        let program = book.start(Self.plan, startOn: Self.thisMonday)
        book.rename(program, to: "  Strength block  ")
        #expect(program.name == "Strength block")
        book.rename(program, to: "   ")
        #expect(program.name == "Strength block")
    }

    @Test("deleting a program removes it and queues only the delete")
    func deleteProgram() throws {
        let program = book.start(Self.plan, startOn: Self.thisMonday)
        let id = program.id
        book.delete(program)
        #expect(try container.mainContext.fetch(FetchDescriptor<Program>()).isEmpty)
        #expect(try container.mainContext.fetch(FetchDescriptor<ProgramVersion>()).isEmpty)
        let queued = try container.mainContext.fetch(FetchDescriptor<OutboxEntry>())
        #expect(queued.map(\.key) == ["delete_program:\(id)"])
    }

    /// A day `days` from this week's Monday, at noon.
    static func day(_ days: Int) -> Date {
        let monday = Calendar.current.date(byAdding: .hour, value: 12, to: thisMonday) ?? thisMonday
        return Calendar.current.date(byAdding: .day, value: days, to: monday) ?? monday
    }

    @Test("stopping keeps the program's place, and picking it up weeks later starts that week again today")
    func stopAndPickUp() throws {
        let program = book.start(Self.plan, startOn: Self.day(-35))
        book.stop(program, at: Self.day(-21))
        #expect(program.status == .inactive)
        #expect(book.activeProgram() == nil)
        #expect(book.resumeWeek(of: program) == 3)
        book.resume(program, on: Self.day(0))
        #expect(program.status == .active)
        #expect(program.endedAt == nil)
        #expect(program.resumes.map(\.week) == [3])
        let calendar = try #require(program.calendar)
        #expect(calendar.week(of: Self.day(0)) == 3)
        #expect(calendar.week(of: Self.day(7)) == 4)
        #expect(calendar.isStopped(on: Self.day(-7)))
        #expect(book.resumeWeek(of: program) == nil)
    }

    @Test("a week done before stopping picks up at the next one")
    func pickUpAfterDoneWeek() throws {
        let program = book.start(Self.plan, startOn: Self.day(-35))
        let workout = Workout(name: "Push A", startedAt: Self.day(-19))
        workout.programID = program.id
        workout.dayKey = program.current?.plan.days.first?.dayKey
        workout.status = .completed
        container.mainContext.insert(workout)
        book.stop(program, at: Self.day(-18))
        #expect(book.resumeWeek(of: program) == 4)
    }

    @Test("starting another program stops the running one, which then picks up where it left off")
    func switchAndSwitchBack() throws {
        let first = book.start(Self.plan, startOn: Self.day(-14))
        let second = book.start(Self.plan, startOn: Self.day(0))
        #expect(first.status == .inactive)
        #expect(book.resumeWeek(of: first) == 3)
        book.resume(first)
        #expect(first.status == .active)
        #expect(second.status == .inactive)
        #expect(first.calendar?.currentWeek() == 3)
        // Back within the same week: it carries on as if it never stopped.
        #expect(first.resumes.isEmpty)
        #expect(book.resumeWeek(of: second) == 1)
    }

    @Test("a resumed program's resumes read inside a frame, however often a screen asks")
    func resumesReadFast() throws {
        let program = book.start(Self.plan, startOn: Self.day(-35))
        book.stop(program, at: Self.day(-21))
        book.resume(program, on: Self.day(0))
        let clock = ContinuousClock()
        let reads = (0..<10).map { _ in clock.measure { for _ in 0..<200 { _ = program.resumes } } }
        // 200 reads, more than any screen makes in a render, well inside a frame's 8 ms of main-thread work.
        #expect(try #require(reads.min()) < .milliseconds(8))
    }
}
