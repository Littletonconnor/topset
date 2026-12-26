import Contracts
import Foundation
import Store
import Testing

@testable import DesignSystem
@testable import Home

@Suite("Legs after a run sheet")
struct LegsAfterRunSheetTests {
    private static let sunday =
        Calendar.current.date(from: DateComponents(year: 2026, month: 12, day: 27)) ?? .distantPast

    private static func date(_ day: Int) -> Date {
        Calendar.current.date(byAdding: .day, value: day, to: sunday) ?? sunday
    }

    private static let upper = ProgramDay(dayKey: "u", name: "Upper", weekday: .tue, prescriptions: [])

    /// A run today, four leg lifts tomorrow and five others on Tuesday.
    private var legs: LegsAfterRun {
        LegsAfterRun(
            day: ProgramDay(dayKey: "l", name: "Lower", weekday: .mon, prescriptions: []), date: Self.date(1), week: 2,
            today: Self.sunday,
            cause: .ran(on: Self.sunday, metres: 14_484, exerciseID: "outdoor-run", isLong: true), longRuns: 1,
            fixes: [.move(to: Self.date(2), with: Self.upper), .move(to: Self.date(3), with: nil), .fewerSets],
            pegs: (0..<7).map { day in
                LegsAfterRun.Peg(
                    date: Self.date(day), lifts: [1: 4, 2: 5][day] ?? 0, hasLegs: day == 1, isDone: false,
                    hasRun: day == 0)
            })
    }

    @Test("a trade puts legs on the later day, both days solid, the runner where the run was")
    func trades() {
        let pegs = LegsAfterRunSheet.pegs(legs, fix: legs.fixes[0])
        #expect(pegs[0] == WeekStacks.Peg(letter: "S", lifts: 0, isSolid: false, isToday: true, hasRun: true))
        #expect(pegs[1] == WeekStacks.Peg(letter: "M", lifts: 5, isSolid: true, isToday: false))
        #expect(pegs[2] == WeekStacks.Peg(letter: "T", lifts: 4, isSolid: true, isToday: false, tag: "Legs"))
        #expect(
            LegsAfterRunSheet.move(legs, fix: legs.fixes[0]) == WeekStacks.Move(from: 1, to: 2, isTrade: true))
    }

    @Test("a move to a free day leaves the first one empty")
    func moves() {
        let pegs = LegsAfterRunSheet.pegs(legs, fix: legs.fixes[1])
        #expect(pegs[1] == WeekStacks.Peg(letter: "M", lifts: 0, isSolid: false, isToday: false))
        #expect(pegs[3] == WeekStacks.Peg(letter: "W", lifts: 4, isSolid: true, isToday: false, tag: "Legs"))
        #expect(LegsAfterRunSheet.move(legs, fix: legs.fixes[1]) == WeekStacks.Move(from: 1, to: 3))
    }

    @Test("fewer sets moves nothing")
    func stays() {
        #expect(LegsAfterRunSheet.pegs(legs, fix: .fewerSets).map(\.lifts) == [0, 4, 5, 0, 0, 0, 0])
        #expect(LegsAfterRunSheet.move(legs, fix: .fewerSets) == nil)
    }
}
