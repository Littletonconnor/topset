import Contracts
import Foundation
import SwiftData
import Testing

@testable import Store

extension ProgramBookTests {
    /// Two weeks of building, two heavier and one of peaking, each with its own lift.
    static let phased = ProgramSpec(
        name: "Winter Strength", goal: "strength", weeks: 2, days: [phaseDay("barbell-bench-press")],
        phaseName: "More Reps",
        laterPhases: [
            PlanPhase(name: "Heavier", weeks: 2, days: [phaseDay("back-squat")]),
            PlanPhase(name: "Peak", weeks: 1, days: [phaseDay("deadlift")]),
        ])

    private static func phaseDay(_ lift: String) -> ProgramDay {
        ProgramDay(dayKey: "", name: "Day A", weekday: .mon, prescriptions: [slot("", lift, load: 185)])
    }

    private func start(on day: Date) throws -> [Program] {
        let first = book.start(Self.phased, startOn: day, at: day)
        let phases = book.phases(of: first)
        try #require(phases.count == 3)
        return phases
    }

    private func train(_ program: Program, on day: Date) {
        let workout = Workout(name: "Day A", startedAt: day)
        workout.programID = program.id
        workout.dayKey = "day-a"
        workout.status = .completed
        container.mainContext.insert(workout)
    }

    private func dates(_ phases: [Program]) -> [String] { phases.map(\.startedOn) }
    private func days(_ offsets: Int...) -> [String] { offsets.map { LocalDate.string(for: Self.day($0)) } }

    @Test("accepting a draft of three phases runs the first and keeps the rest waiting, dated one after another")
    func acceptsPhases() throws {
        var spec = Self.phased
        spec.startOn = LocalDate.string(for: Self.day(0))
        let draft = try proposal(.newProgram(spec))
        try book.accept(draft)
        let first = try #require(book.activeProgram())
        let phases = book.phases(of: first)
        #expect(phases.map(\.status) == [.active, .waiting, .waiting])
        #expect(phases.compactMap(\.phase?.name) == ["More Reps", "Heavier", "Peak"])
        #expect(phases.map(\.name) == Array(repeating: "Winter Strength", count: 3))
        #expect(dates(phases) == days(0, 14, 28))
        #expect(phases.map { $0.current?.plan.leadLift } == ["barbell-bench-press", "back-squat", "deadlift"])
        #expect(first.current?.plan.laterPhases.isEmpty == true)
        #expect(phases[1].current?.proposalID == draft.id)
        #expect(try changes().count == 1, "one accept, one line")
    }

    @Test("phase two starts on its day, and phase three after it")
    func nextPhaseStarts() throws {
        let phases = try start(on: Self.day(0))
        train(phases[0], on: Self.day(12))
        #expect(!book.startWaiting(at: Self.day(13)))
        #expect(book.startWaiting(at: Self.day(14)))
        #expect(phases.map(\.status) == [.inactive, .active, .waiting])
        #expect(phases[0].endedAt.map { LocalDate.string(for: $0) } == days(13).first)
        #expect(phases[1].calendar?.week(of: Self.day(14)) == 1)
        #expect(!phases[0].neverRan)
        train(phases[1], on: Self.day(27))
        #expect(book.startWaiting(at: Self.day(28)))
        #expect(phases.map(\.status) == [.inactive, .inactive, .active])
    }

    @Test("What's next? waits for the last phase, and earlier phases don't count as earlier runs")
    func whatsNextWaits() throws {
        let phases = try start(on: Self.day(0))
        let reviewer = BlockReviewer(context: container.mainContext)
        #expect(reviewer.checkIn(for: phases[0], calendar: .current) == nil)
        #expect(reviewer.blockNumber(of: phases[2]) == 1)
    }

    @Test("a week longer moves every phase after it")
    func editMovesPhases() throws {
        let phases = try start(on: Self.day(0))
        var plan = try #require(phases[0].current?.plan)
        plan.weeks = 3
        book.save(plan, to: phases[0])
        #expect(dates(phases) == days(0, 21, 35))
    }

    @Test("two weeks away hold phase two, and picking up where they left moves it")
    func timeOffMovesPhases() throws {
        let phases = try start(on: Self.day(-28))
        var plan = try #require(phases[0].current?.plan)
        plan.weeks = 3
        book.save(plan, to: phases[0], at: Self.day(-28))
        train(phases[0], on: Self.day(-28))
        #expect(!book.startWaiting(at: Self.day(0)), "they come back to the phase they left")
        #expect(phases[0].status == .active)
        book.pickUp(phases[0], on: Self.day(0))
        let last = try #require(phases[0].calendar.map { $0.lastDate(week: $0.weeks) })
        let next = try #require(Calendar.current.date(byAdding: .day, value: 1, to: last))
        #expect(phases[1].startedOn == LocalDate.string(for: next))
        #expect(phases[1].startedOn > LocalDate.string(for: Self.day(0)))
    }

    @Test("a missed week holds phase two until the lifter answers: picking up moves it, going on starts it")
    func missedWeekHoldsPhase() throws {
        let defaults = try #require(UserDefaults(suiteName: "phases-\(UUID().uuidString)"))
        let book = ProgramBook(context: container.mainContext, defaults: defaults)
        // The last thing they did was no day of the program, so all of week 1 is still to do.
        let other = Workout(name: "Something else", startedAt: Self.day(-9))
        other.status = .completed
        container.mainContext.insert(other)
        for picksUp in [true, false] {
            let phases = try start(on: Self.day(-14))
            let question = try #require(book.timeOff(of: phases[0], at: Self.day(0)))
            #expect(!book.startWaiting(at: Self.day(0)))
            if picksUp {
                book.pickUp(phases[0], after: question, on: Self.day(0))
                #expect(phases.map(\.status) == [.active, .waiting, .waiting])
                #expect(phases[1].startedOn > LocalDate.string(for: Self.day(0)))
            } else {
                book.goOn(phases[0], at: Self.day(0))
                #expect(phases.map(\.status) == [.inactive, .active, .waiting])
            }
            for phase in phases { container.mainContext.delete(phase) }
        }
    }

    @Test("stopping a phase stops the ones after it, and picking it up puts them back")
    func stopAndResumePhases() throws {
        let phases = try start(on: Self.day(-7))
        book.stop(phases[0], at: Self.day(-6))
        #expect(phases.allSatisfy { $0.status == .inactive })
        #expect(phases.map(\.neverRan) == [false, true, true])
        #expect(!book.startWaiting(at: Self.day(10)))
        book.resume(phases[0], on: Self.day(1), at: Self.day(1))
        #expect(phases.map(\.status) == [.active, .waiting, .waiting])
        let last = try #require(phases[0].calendar.map { $0.lastDate(week: $0.weeks) })
        #expect(phases[1].startedOn > LocalDate.string(for: last))
    }

    @Test("another program takes the place of every phase")
    func anotherProgramReplacesPhases() throws {
        let phases = try start(on: Self.day(0))
        let other = book.start(Self.plan, startOn: Self.day(0), at: Self.day(0))
        #expect(phases.allSatisfy { $0.status == .inactive })
        #expect(!book.startWaiting(at: Self.day(60)))
        #expect(book.activeProgram()?.id == other.id)
        let entry = try #require(try changes().first { $0.programID == other.id })
        book.undo(entry)
        #expect(phases.map(\.status) == [.active, .waiting, .waiting], "undo brings them back")
    }

    @Test("undoing the accept takes every phase back")
    func undoPhases() throws {
        let phases = try start(on: Self.day(0))
        let entry = try #require(try changes().first)
        book.undo(entry)
        #expect(phases.allSatisfy { $0.status == .inactive })
        #expect(book.waitingProgram() == nil)
    }

    @Test("deleting the running phase deletes the ones that wait; deleting one that waits closes the gap")
    func deletePhases() throws {
        let phases = try start(on: Self.day(0))
        book.delete(phases[1])
        let left = book.phases(of: phases[0])
        #expect(dates(left) == days(0, 14))
        #expect(left.map(\.phase?.of) == [2, 2])
        #expect(left.map(\.phase?.number) == [1, 2])
        book.delete(phases[0])
        #expect(try container.mainContext.fetch(FetchDescriptor<Program>()).isEmpty)
    }

    @Test("renaming one phase renames them all")
    func renamePhases() throws {
        let phases = try start(on: Self.day(0))
        book.rename(phases[0], to: "Winter")
        #expect(phases.allSatisfy { $0.name == "Winter" })
    }

    @Test("a later phase takes its percents from the max the one before it ended on")
    func carriesMaxes() throws {
        func plan(_ pct: Double, max: Double?) -> [ProgramDay] {
            var lift = Self.slot("", "back-squat", load: 0)
            lift.target = .percentOfE1RM(pct, maxLb: max)
            return [ProgramDay(dayKey: "", name: "Day A", weekday: .mon, prescriptions: [lift])]
        }
        let spec = ProgramSpec(
            name: "Percents", goal: "strength", weeks: 2, days: plan(75, max: 300),
            laterPhases: [PlanPhase(name: "Heavier", weeks: 2, days: plan(85, max: 300))])
        let first = book.start(spec, startOn: Self.day(0), at: Self.day(0))
        book.setMax(315, of: "back-squat", in: first, at: Self.day(10))
        train(first, on: Self.day(12))
        #expect(book.startWaiting(at: Self.day(14)))
        #expect(book.activeProgram()?.current?.plan.maxLb(of: "back-squat") == 315)
    }

    @Test("a phase's place reaches the server and comes back to a new phone still waiting, even past its day")
    func phaseSyncs() async throws {
        let phases = try start(on: Self.day(-28))
        let upload = try #require(phases[1].upload(changes: []))
        #expect(upload.status == .inactive)
        #expect(upload.endedOn == nil)
        #expect(upload.phase?.number == 2)
        let records = phases.compactMap { phase -> ProgramRecord? in
            guard let sent = phase.upload(changes: []) else { return nil }
            return ProgramRecord(
                program: .init(
                    id: sent.id, name: sent.name, goal: sent.goal, status: sent.status, startedOn: sent.startedOn,
                    endedOn: sent.endedOn, phase: sent.phase, origin: sent.origin, createdAt: phase.createdAt),
                versions: sent.versions, overrides: [])
        }
        let other = try TopsetStore.makeContainer(inMemory: true)
        await SyncEngine(modelContainer: other).mergePrograms(records, at: .now)
        let restored = ProgramBook(context: other.mainContext)
        let first = try #require(restored.activeProgram())
        #expect(restored.phases(of: first).map(\.status) == [.active, .waiting, .waiting])
        #expect(restored.phases(of: first).map(\.startedOn) == dates(phases))
    }
}
