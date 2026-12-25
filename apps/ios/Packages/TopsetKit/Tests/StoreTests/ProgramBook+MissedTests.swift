import Contracts
import Foundation
import SwiftData
import Testing

@testable import Store

@MainActor
@Suite("A missed workout, answered on Today")
struct ProgramBookMissedTests {
    let container: ModelContainer
    let defaults: UserDefaults
    var book: ProgramBook { ProgramBook(context: container.mainContext) }

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        defaults = try #require(UserDefaults(suiteName: "missed-\(UUID().uuidString)"))
    }

    /// Full body Monday, Wednesday and Friday, or upper Monday and lower Wednesday and Friday.
    private func start(upperLower: Bool = false, deload: PlanDeload? = nil) -> Program {
        func lift(_ id: String) -> Prescription {
            Prescription(slotKey: "", exerciseID: id, sets: 3, reps: WireRange(min: 6, max: 8), target: .rpe)
        }
        let days: [(String, Weekday, [String])] =
            upperLower
            ? [
                ("Upper", .mon, ["barbell-bench-press", "barbell-row"]), ("Lower A", .wed, ["back-squat"]),
                ("Lower B", .fri, ["leg-press"]),
            ]
            : [
                ("Full A", .mon, ["back-squat", "barbell-bench-press", "barbell-row"]),
                ("Full B", .wed, ["leg-press", "dumbbell-bench-press", "lat-pulldown"]),
                ("Full C", .fri, ["back-squat", "barbell-bench-press", "barbell-row"]),
            ]
        return book.start(
            ProgramSpec(
                name: "Three days", goal: "strength", weeks: 6, deload: deload,
                days: days.map { ProgramDay(dayKey: "", name: $0.0, weekday: $0.1, prescriptions: $0.2.map(lift)) }),
            startOn: Self.monday)
    }

    /// This week's Monday, then mornings after it.
    private static let monday = ProgramCalendar.nextMonday(
        after: Calendar.current.date(byAdding: .day, value: -6, to: .now) ?? .now)
    private func morning(_ days: Int) -> Date {
        Self.monday.addingTimeInterval(Double(days) * 86_400 + 8 * 3600)
    }

    @Test("one tap moves it to today, and Undo brings the row back")
    func moves() throws {
        let program = start(upperLower: true)
        let missed = try #require(book.missedDay(at: morning(1), defaults: defaults))
        #expect(missed.day.name == "Upper")
        #expect(MissedText.title(missed) == "Move Upper to today?")
        #expect(MissedText.detail(missed) == "It was planned for Monday")
        let entries = book.fix(missed.day, missed.best, in: program, at: morning(1))
        #expect(entries.count == 1)
        #expect(MissedText.done(missed.day, missed.best, today: missed.today) == "Upper moved to today")
        #expect(
            book.datedChanges(in: program, weeks: 1...1).first?.runsOn == Calendar.current.startOfDay(for: morning(1)))
        #expect(book.missedDay(at: morning(1), defaults: defaults) == nil)
        for entry in entries { book.undo(entry) }
        #expect(book.missedDay(at: morning(1), defaults: defaults)?.day.name == "Upper")
    }

    @Test("a suggestion nobody answers goes once its day has passed")
    func passes() {
        _ = start(upperLower: true)
        #expect(book.missedDay(at: morning(1), defaults: defaults) != nil)
        #expect(book.missedDay(at: morning(3), defaults: defaults)?.day.name == "Lower A")
    }

    @Test("with no free day its first lifts join the next workout, two sets each, and it is no longer waited for")
    func joins() throws {
        let program = start()
        let missed = try #require(book.missedDay(at: morning(1), defaults: defaults))
        #expect(MissedText.title(missed) == "Add Full A to Wednesday?")
        let entries = book.fix(missed.day, missed.best, in: program, at: morning(1))
        #expect(entries.count == 2)
        let days = try #require(program.current?.plan.days)
        let opening = book.opening(days[1], in: program, on: morning(2))
        // After the day's own first two lifts, ahead of its smaller ones.
        #expect(
            opening.day.prescriptions.map(\.exerciseID) == [
                "leg-press", "dumbbell-bench-press", "back-squat", "barbell-bench-press", "lat-pulldown",
            ])
        #expect(opening.day.prescriptions[2].sets == 2)
        #expect(opening.joined.values.allSatisfy { $0.weekday == .mon })
        let changes = book.datedChanges(in: program, weeks: 1...1)
        #expect(changes.first { $0.dayKey == days[1].dayKey }?.onlyAdds == true)
        #expect(changes.first { $0.dayKey == days[0].dayKey }?.kind == .rest)
        // Next week runs as written.
        #expect(book.opening(days[1], in: program, on: morning(9)).day.prescriptions.count == 3)
    }

    @Test("putting a day back takes its lifts out of the workout they joined")
    func putBack() throws {
        let program = start()
        let missed = try #require(book.missedDay(at: morning(1), defaults: defaults))
        _ = book.fix(missed.day, missed.best, in: program, at: morning(1))
        book.putBack(missed.day, in: program, week: 1, at: morning(1))
        #expect(book.datedChanges(in: program, weeks: 1...1).isEmpty)
    }

    @Test("skipped, it isn't asked about again")
    func skips() throws {
        let program = start(upperLower: true)
        let missed = try #require(book.missedDay(at: morning(1), defaults: defaults))
        #expect(book.fix(missed.day, .skip, in: program, at: morning(1)).count == 1)
        #expect(book.missedDay(at: morning(1), defaults: defaults) == nil)
    }

    @Test("nothing in a lighter week")
    func lighterWeek() {
        _ = start(upperLower: true, deload: PlanDeload(weeks: [1]))
        #expect(book.missedDay(at: morning(1), defaults: defaults) == nil)
    }
}
