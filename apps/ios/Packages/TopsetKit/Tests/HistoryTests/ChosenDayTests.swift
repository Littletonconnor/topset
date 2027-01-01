import Contracts
import Foundation
import Testing

@testable import History
@testable import Store

@Suite("A tapped day of the calendar")
struct ChosenDayTests {
    private func date(_ day: Int, hour: Int = 0) -> Date {
        DateComponents(calendar: .current, year: 2026, month: 12, day: day, hour: hour).date ?? .now
    }

    private func chosen(_ day: Int) -> ChosenDay {
        ChosenDay(key: LocalDate.string(for: date(day)), date: date(day))
    }

    private func workout(_ id: String, _ day: Int, hour: Int) -> TrainedMonth.Row {
        TrainedMonth.Row(
            id: id, key: LocalDate.string(for: date(day)), date: date(day, hour: hour), name: id,
            exerciseID: "deadlift", lead: "", isBest: false)
    }

    private func planned(_ day: Int) -> PlannedRow {
        PlannedRow(
            week: 3, day: ProgramDay(dayKey: "lower", name: "Lower", weekday: .thu, prescriptions: []), date: date(day))
    }

    @Test("it holds its own workouts alone, newest first")
    func workouts() {
        let rows = [workout("E", 24, hour: 18), workout("Walk", 24, hour: 12), workout("D", 23, hour: 18)]
        #expect(chosen(24).entries(rows, [], planned: []).map(\.id) == ["E", "Walk"])
        #expect(chosen(22).entries(rows, [], planned: []).isEmpty)
    }

    @Test("a planned workout shows until one is done that day")
    func plan() {
        #expect(chosen(24).entries([], [], planned: [planned(24)]).map(\.id) == ["planned-3-lower"])
        #expect(chosen(24).entries([workout("E", 24, hour: 9)], [], planned: [planned(24)]).map(\.id) == ["E"])
    }

    @Test("a rest day says so, on its own day only")
    func rest() {
        let rest = OffDays.Row(id: "o17", date: date(17), name: "Lower", summary: "Rest day", reason: "Sick")
        #expect(chosen(17).entries([], [rest], planned: []).map(\.id) == ["o17"])
        #expect(chosen(18).entries([], [rest], planned: []).isEmpty)
    }

    @Test("a day with nothing on it says what it is from today")
    func nothing() {
        let now = date(24, hour: 9)
        #expect(chosen(23).nothing(now: now) == "No workout")
        #expect(chosen(24).nothing(now: now) == "No workout yet")
        #expect(chosen(25).nothing(now: now) == "Nothing planned")
        #expect(chosen(24).title(now: now) == "Today")
        #expect(chosen(23).title(now: now) != "Today")
    }
}
