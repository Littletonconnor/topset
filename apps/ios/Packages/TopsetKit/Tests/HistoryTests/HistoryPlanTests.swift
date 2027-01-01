import Contracts
import Foundation
import Store
import SwiftData
import Testing

@testable import History

@MainActor
@Suite("What the calendar reads of the programs")
struct HistoryPlanTests {
    private let container: ModelContainer
    private var context: ModelContext { container.mainContext }
    private var book: ProgramBook { ProgramBook(context: context) }
    /// The first of a month, so a program starting on it runs through that month's page.
    private let first = HistoryMonths.start(of: .now)

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
    }

    private func start() -> Store.Program {
        book.start(
            ProgramSpec(
                name: "Upper/Lower", goal: "muscle", weeks: 8,
                days: [ProgramDay(dayKey: "", name: "Push A", weekday: .wed, prescriptions: [])]),
            startOn: first)
    }

    private func overrides() throws -> [SessionOverride] { try context.fetch(ProgramQuery.standingOverrides()) }

    @Test("a month shows the program's days from today on, and none once it has gone by")
    func planned() throws {
        _ = start()
        let plan = HistoryPlan(overrides: [], key: [], from: context)
        let grid = MonthGrid(month: first)
        let wednesdays = Set(
            grid.cells.filter { cell in
                cell.date.map { Calendar.iso.component(.weekday, from: $0) == 4 } ?? false
            }
            .compactMap(\.key))
        #expect(plan.days.count == 1)
        #expect(plan.planned(in: grid, now: first) == wednesdays)
        #expect(plan.planned(in: grid, now: grid.interval.end).isEmpty)
        #expect(HistoryPlan().planned(in: grid, now: first).isEmpty)
    }

    @Test("a week's change shows whichever week it is in, and goes once undone")
    func changes() throws {
        let program = start()
        let day = try #require(program.current?.plan.days.first)
        let inWeekThree = first.addingTimeInterval(15 * 86_400)
        let override = try #require(book.changeThisWeek([.skipDay], day: day, in: program, at: inWeekThree))
        let plan = HistoryPlan(overrides: try overrides(), key: [], from: context)
        #expect(plan.changes.map(\.week) == [3])
        #expect(plan.changes.map(\.kind) == [.rest])

        override.deletedAt = .now
        #expect(HistoryPlan(overrides: try overrides(), key: [], from: context).changes.isEmpty)
    }

    @Test("a day moved within the month is planned on its new date")
    func moved() throws {
        let program = start()
        let day = try #require(program.current?.plan.days.first)
        let grid = MonthGrid(month: first)
        let before = HistoryPlan(overrides: [], key: [], from: context).planned(in: grid, now: first)
        let wednesday = try #require(before.min().flatMap { LocalDate.date(from: $0) })
        let thursday = LocalDate.string(for: wednesday.addingTimeInterval(86_400))
        _ = try #require(book.changeThisWeek([.moveDay(to: thursday)], day: day, in: program, at: wednesday))
        let after = HistoryPlan(overrides: try overrides(), key: [], from: context).planned(in: grid, now: first)
        #expect(after == before.subtracting([LocalDate.string(for: wednesday)]).union([thursday]))

        let plan = HistoryPlan(overrides: try overrides(), key: [], from: context)
        #expect(plan.rows(on: wednesday).isEmpty)
        #expect(plan.rows(on: wednesday.addingTimeInterval(86_400)).map(\.name) == ["Push A"])
    }

    @Test("a planned day names its workout and the week a tap opens")
    func rows() throws {
        _ = start()
        let plan = HistoryPlan(overrides: [], key: [], from: context)
        let planned = plan.planned(in: MonthGrid(month: first), now: first).sorted()
        let second = try #require(planned.dropFirst().first.flatMap { LocalDate.date(from: $0) })
        let row = try #require(plan.rows(on: second).first)
        #expect(plan.rows(on: second).count == 1)
        #expect(row.name == "Push A")
        #expect(row.week == 2)
        #expect(plan.rows(on: second.addingTimeInterval(86_400)).isEmpty)
        #expect(HistoryPlan().rows(on: second).isEmpty)
    }

    @Test("the month before a month")
    func before() {
        let january = HistoryMonths.start(of: Date(timeIntervalSince1970: 1_800_000_000))
        #expect(HistoryMonths.away(HistoryMonths.before(january), from: january) == 1)
    }
}
