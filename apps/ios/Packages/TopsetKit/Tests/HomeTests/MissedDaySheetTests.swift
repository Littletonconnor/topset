import Contracts
import DesignSystem
import Foundation
import Store
import Testing

@testable import Home

@Suite("Missed workout sheet")
struct MissedDaySheetTests {
    private static let monday =
        Calendar.current.date(from: DateComponents(year: 2026, month: 12, day: 14)) ?? .distantPast

    private static func date(_ day: Int) -> Date {
        Calendar.current.date(byAdding: .day, value: day, to: monday) ?? monday
    }

    /// Tuesday's three lifts missed, today Wednesday.
    private var missed: MissedDay {
        let lifts = ["barbell-bench-press", "barbell-row", "overhead-press"].enumerated().map { index, id in
            Prescription(
                slotKey: "a.\(index + 1)", exerciseID: id, sets: 3, reps: WireRange(min: 6, max: 8), target: .rpe)
        }
        return MissedDay(
            day: ProgramDay(dayKey: "a", name: "Upper A", weekday: .tue, prescriptions: lifts), date: Self.date(1),
            today: Self.date(2),
            choices: [
                MissedDay.Choice(fix: .move(to: Self.date(2)), near: nil, next: nil),
                MissedDay.Choice(fix: .skip, near: nil, next: nil),
            ],
            week: (0..<7).map {
                MissedDay.Peg(
                    date: Self.date($0), lifts: $0 == 0 ? 4 : 0, name: $0 == 0 ? "Lower A" : nil, isDone: $0 == 0)
            })
    }

    @Test("the picture puts the workout where the choice moves it, its outline left where it was")
    func moves() {
        let pegs = MissedDaySheet.pegs(missed, choice: missed.choices[0])
        #expect(pegs[0] == WeekStacks.Peg(letter: "M", lifts: 4, isSolid: true, isToday: false, tag: "Lower"))
        #expect(pegs[1] == WeekStacks.Peg(letter: "T", lifts: 0, isSolid: false, isToday: false, gone: 3))
        #expect(pegs[2] == WeekStacks.Peg(letter: "W", lifts: 3, isSolid: true, isToday: true, tag: "Upper"))
        #expect(MissedDaySheet.move(missed, choice: missed.choices[0]) == WeekStacks.Move(from: 1, to: 2))
    }

    @Test("skipping it moves nothing and says so over its outline")
    func skips() {
        let pegs = MissedDaySheet.pegs(missed, choice: missed.choices[1])
        #expect(
            pegs[1] == WeekStacks.Peg(letter: "T", lifts: 0, isSolid: false, isToday: false, tag: "Skipped", gone: 3))
        #expect(pegs[2] == WeekStacks.Peg(letter: "W", lifts: 0, isSolid: false, isToday: true))
        #expect(MissedDaySheet.move(missed, choice: missed.choices[1]) == nil)
    }
}
