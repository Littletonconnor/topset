import Contracts
import Foundation
import HistoryFiles
import SwiftData
import Testing
import Training

@testable import Store

@MainActor
@Suite("A leg day after a long run, answered on Today")
struct ProgramBookLegsAfterRunTests {
    let container: ModelContainer
    var book: ProgramBook { ProgramBook(context: container.mainContext) }

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
    }

    /// This week's Monday, then mornings after it. The program starts on it.
    private static let monday = ProgramCalendar.nextMonday(
        after: Calendar.current.date(byAdding: .day, value: -6, to: .now) ?? .now)
    private func morning(_ days: Int) -> Date {
        let day = Calendar.current.date(byAdding: .day, value: days, to: Self.monday) ?? Self.monday
        return day.addingTimeInterval(8 * 3600)
    }

    /// Lower Monday, Upper Tuesday, Lower Thursday.
    private func start(deload: PlanDeload? = nil) -> Program {
        func lift(_ id: String, _ sets: Int) -> Prescription {
            Prescription(slotKey: "", exerciseID: id, sets: sets, reps: WireRange(min: 6, max: 8), target: .rpe)
        }
        return book.start(
            ProgramSpec(
                name: "Split", goal: "strength", weeks: 6, deload: deload,
                days: [
                    ProgramDay(
                        dayKey: "", name: "Lower A", weekday: .mon,
                        prescriptions: [lift("back-squat", 6), lift("seated-leg-curl", 3), lift("plank", 3)]),
                    ProgramDay(
                        dayKey: "", name: "Upper", weekday: .tue,
                        prescriptions: [lift("barbell-bench-press", 3), lift("barbell-row", 3)]),
                    ProgramDay(
                        dayKey: "", name: "Lower B", weekday: .thu, prescriptions: [lift("leg-press", 3)]),
                ]), startOn: Self.monday, at: Self.monday)
    }

    private func runLong(on days: [Int], minutes: Double = 80) {
        for day in days {
            WorkoutLog(context: container.mainContext).logRun(
                RunEntry(
                    exerciseID: "outdoor-run", startedAt: morning(day), metres: 9 * 1609.344, seconds: minutes * 60))
        }
    }

    @Test("Swap trades next week's two days, and Undo puts both back")
    func swaps() async throws {
        let program = start()
        runLong(on: [6])
        let legs = try #require(await book.legsAfterRun(at: morning(6)))
        let entries = book.fix(legs, legs.best, in: program, at: morning(6))
        #expect(entries.count == 2)
        #expect(LegsText.done(legs.best, of: legs) == "Monday and Tuesday swapped")
        let moved = book.datedChanges(in: program, weeks: 1...3)
        #expect(moved.map(\.week) == [2, 2])
        #expect(
            moved.map(\.runsOn) == [morning(8), morning(7)].map { Calendar.current.startOfDay(for: $0) })
        #expect(await book.legsAfterRun(at: morning(6)) == nil)
        // Monday opens on the upper day.
        let calendar = try #require(program.calendar)
        let next = calendar.upNext(
            program.current?.plan.days ?? [], log: ProgramLog(programID: program.id, logged: []), from: morning(7),
            changes: moved)
        #expect(next?.day.name == "Upper")
        for entry in entries { book.undo(entry) }
        #expect(book.datedChanges(in: program, weeks: 1...3).isEmpty)
        #expect(await book.legsAfterRun(at: morning(6)) == legs)
    }

    @Test("Swap every week trades the weekdays from next week on, and Undo brings the program back")
    func everyWeek() async throws {
        let program = start()
        runLong(on: [-8, -1, 6])
        let legs = try #require(await book.legsAfterRun(at: morning(6)))
        let weekly = try #require(legs.fixes.first { $0.id == "every-week" })
        let entries = book.fix(legs, weekly, in: program, at: morning(6))
        #expect(entries.count == 1)
        #expect(program.current?.plan.days.map(\.name) == ["Upper", "Lower A", "Lower B"])
        #expect(program.current?.plan.days.map(\.weekday) == [.mon, .tue, .thu])
        #expect(program.current?.effectiveFromWeek == 2)
        #expect(await book.legsAfterRun(at: morning(6)) == nil)
        for entry in entries { book.undo(entry) }
        #expect(program.current?.plan.days.map(\.name) == ["Lower A", "Upper", "Lower B"])
    }

    @Test("Fewer leg sets leaves two of each leg lift, at any number to start with, and the rest alone")
    func fewerSets() async throws {
        let program = start()
        runLong(on: [6])
        let legs = try #require(await book.legsAfterRun(at: morning(7)))
        #expect(book.fix(legs, .fewerSets, in: program, at: morning(7)).count == 1)
        let slots = book.thisWeek(legs.day, in: program, at: morning(7)).slots
        #expect(slots.map(\.prescription.sets) == [2, 2, 3])
        #expect(slots.allSatisfy { $0.loadPct == 0 })
        #expect(book.thisWeek(legs.day, in: program, at: morning(14)).slots.first?.prescription.sets == 6)
        #expect(await book.legsAfterRun(at: morning(7)) == nil)
    }

    @Test("nothing in a lighter week, or for a lifter who doesn't run")
    func nothing() async {
        _ = start(deload: PlanDeload(weeks: [2]))
        #expect(await book.legsAfterRun(at: morning(6)) == nil)
        runLong(on: [6])
        #expect(await book.legsAfterRun(at: morning(6)) == nil)
    }

    @Test("the lifter who runs long before leg day opens on the offer")
    func seed() async throws {
        let defaults = try #require(UserDefaults(suiteName: "long-run-\(UUID().uuidString)"))
        DemoSeed.apply("long-run", to: container.mainContext, defaults: defaults)
        let legs = try #require(await book.legsAfterRun())
        #expect(legs.fixes.map(\.id) == ["move", "every-week", "fewer-sets"])
        #expect(legs.day.name == "Lower A")
        #expect(legs.longRuns == 4)
        #expect(await book.missedDay(defaults: defaults) == nil)
    }

    @Test("finding it stays inside its budget with a year of history")
    func budget() async throws {
        let calendar = Calendar.iso
        var lines = ["Date,Workout Name,Exercise Name,Weight (lbs),Reps"]
        for day in stride(from: 10, to: 375, by: 3) {
            let date = Self.monday.addingTimeInterval(Double(-day) * 86_400)
            lines.append(
                "\(LocalDate.string(for: date, calendar: calendar)) 12:00:00,Bench,Bench Press (Barbell),135,8")
        }
        let file = try HistoryFile.read(lines.joined(separator: "\n"))
        HistoryImporter(context: container.mainContext).apply(file, fileName: "history.csv")
        _ = start()
        runLong(on: Array(stride(from: -358, through: 2, by: 4)), minutes: 30)
        runLong(on: [6])
        let limit = try Self.budget("legs_after_run")
        // One untimed read first: the process's first SwiftData fetch is a launch cost.
        #expect(await book.legsAfterRun(at: morning(6)) != nil)
        var times: [Duration] = []
        for _ in 0..<20 {
            let clock = ContinuousClock()
            let began = clock.now
            _ = await book.legsAfterRun(at: morning(6))
            times.append(clock.now - began)
        }
        // The fastest: the shared runner pausing the test only adds to a run; slower work slows them all.
        let fastest = try #require(times.min())
        #expect(fastest < .milliseconds(limit), "legs_after_run took \(fastest), budget \(limit) ms")
    }

    /// A budget's limit in milliseconds from perf-budgets.json at the repo root.
    private static func budget(_ id: String, file: String = #filePath) throws -> Int {
        var root = URL(filePath: file)
        // Tests/StoreTests/ProgramBook+LegsAfterRunTests.swift is seven levels below the root.
        for _ in 0..<7 { root.deleteLastPathComponent() }
        let data = try Data(contentsOf: root.appending(path: "perf-budgets.json"))
        let object = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        let budgets = object?["budgets"] as? [[String: Any]] ?? []
        return try #require(budgets.first { $0["id"] as? String == id }?["limit"] as? Int)
    }
}
