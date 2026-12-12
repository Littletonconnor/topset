import Contracts
import DesignSystem
import Foundation
import Store
import SwiftData
import Testing

@testable import Programs

@MainActor
@Suite("Program timeline")
struct ProgramTimelineTests {
    let container: ModelContainer
    let book: ProgramBook

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        book = ProgramBook(context: container.mainContext)
    }

    static let plan = ProgramSpec(
        name: "Strength", goal: "strength", weeks: 8,
        days: [
            ProgramDay(
                dayKey: "", name: "Squat", weekday: .mon,
                prescriptions: [
                    Prescription(
                        slotKey: "", exerciseID: "back-squat", sets: 4, reps: WireRange(min: 4, max: 6),
                        target: .load(lb: 235))
                ])
        ])

    @Test("versions come newest first, the live one tagged Current and an undone one tagged Undone")
    func tags() throws {
        let program = book.start(Self.plan, startOn: .now)
        var next = try #require(program.current?.plan)
        next.days[0].prescriptions[0].sets = 5
        book.save(next, to: program)
        let entries = try container.mainContext.fetch(ProgramQuery.changes())
        let edit = try #require(entries.first { $0.action == .versionCreated })
        book.undo(edit)
        let rows = ProgramTimeline(program: program, entries: try container.mainContext.fetch(ProgramQuery.changes()))
            .rows
        #expect(rows.map(\.target) == [.version(3), .version(2), .version(1)])
        #expect(rows.map(\.tag) == [.current, .undone, nil])
        #expect(rows.first?.who == .undo)
        #expect(rows.last?.title == "Built the program")
    }

    @Test("times read today at, yesterday at, then the date")
    func when() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "America/Chicago"))
        let now = try Date("2026-12-12T18:00:00Z", strategy: .iso8601)
        let earlier = try Date("2026-12-12T14:04:00Z", strategy: .iso8601)
        let yesterday = try Date("2026-12-11T14:04:00Z", strategy: .iso8601)
        let older = try Date("2026-12-08T14:04:00Z", strategy: .iso8601)
        #expect(ProgramTimeline.when(earlier, now: now, calendar: calendar).hasPrefix("today at "))
        #expect(ProgramTimeline.when(yesterday, now: now, calendar: calendar).hasPrefix("yesterday at "))
        #expect(!ProgramTimeline.when(older, now: now, calendar: calendar).contains("at"))
    }
}
