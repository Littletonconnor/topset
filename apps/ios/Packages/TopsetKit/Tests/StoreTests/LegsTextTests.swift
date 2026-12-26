import Contracts
import Foundation
import Testing

@testable import Store

@Suite("The words on the leg day sheet")
struct LegsTextTests {
    /// Sunday, the day of the run; leg day is Monday.
    private static let sunday =
        Calendar.current.date(from: DateComponents(year: 2026, month: 12, day: 27)) ?? .distantPast
    private static let monday = date(1)
    private static let tuesday = date(2)
    private static let upper = ProgramDay(dayKey: "u", name: "Upper A", weekday: .tue, prescriptions: [])

    private static func date(_ day: Int) -> Date {
        Calendar.current.date(byAdding: .day, value: day, to: sunday) ?? sunday
    }

    private func legs(_ fixes: [LegsAfterRun.Fix], today: Date = sunday, anyDays: Bool = false) -> LegsAfterRun {
        let lifts = [4, 4, 3, 2].enumerated().map { index, sets in
            Prescription(
                slotKey: "l.\(index)", exerciseID: index < 2 ? "back-squat" : "barbell-row", sets: sets,
                reps: WireRange(min: 6, max: 8), target: .rpe)
        }
        return LegsAfterRun(
            day: ProgramDay(dayKey: "l", name: "Lower A", weekday: .mon, prescriptions: lifts), date: Self.monday,
            week: 2, today: today,
            cause: .ran(on: Self.sunday, metres: 9 * 1609.344, exerciseID: "outdoor-run", isLong: true), longRuns: 3,
            fixes: fixes,
            pegs: anyDays
                ? []
                : [.init(date: Self.monday, lifts: 4, name: "Lower A", hasLegs: true, isDone: false, hasRun: false)])
    }

    @Test("the reason names the run and leg day by how far off they are")
    func reason() {
        #expect(LegsText.reason(legs([.fewerSets])) == "You ran 9 mi today. Lower A tomorrow would be on tired legs.")
        #expect(
            LegsText.reason(legs([.fewerSets], today: Self.monday))
                == "You ran 9 mi yesterday. Lower A today would be on tired legs.")
    }

    @Test("a trade says where both workouts go, this week or every week")
    func trade() {
        let move = LegsAfterRun.Fix.move(to: Self.tuesday, with: Self.upper)
        let everyWeek = LegsAfterRun.Fix.everyWeek(to: Self.tuesday, with: Self.upper)
        let legs = self.legs([move, everyWeek, .fewerSets])
        #expect(LegsText.heading(legs) == "Give your legs a day")
        #expect(LegsText.change(move, of: legs) == "Lower A moves to Tuesday")
        #expect(LegsText.effect(move, of: legs) == "Upper A takes Monday")
        #expect(LegsText.change(everyWeek, of: legs) == "Lower A on Tuesdays from now on")
        #expect(LegsText.effect(everyWeek, of: legs) == "Upper A takes Mondays")
        #expect(LegsText.sheetButton(everyWeek) == "Swap every week")
        #expect(LegsText.why(.fewerSets, of: legs) == "If Tuesday doesn’t work for you")
    }

    @Test("a move to a free day leaves leg day's own day free")
    func move() {
        let move = LegsAfterRun.Fix.move(to: Self.tuesday, with: nil)
        #expect(LegsText.effect(move, of: legs([move])) == "Monday is left free")
        #expect(LegsText.sheetButton(move) == "Move")
    }

    @Test("fewer sets alone says what stays, and with no picture, what comes off")
    func fewerSets() {
        let legs = self.legs([.fewerSets])
        #expect(LegsText.heading(legs) == "Go easier on your legs")
        #expect(LegsText.change(.fewerSets, of: legs) == "Lower A stays on Monday, but lighter")
        #expect(LegsText.why(.fewerSets, of: legs) == "You still do every lift")
        // Four of its 13 sets come off: one of its four lifts' worth.
        #expect(legs.liftsCut == 1)
        #expect(
            LegsText.why(.fewerSets, of: self.legs([.fewerSets], anyDays: true))
                == "2 sets of each leg lift, same weights")
    }
}
