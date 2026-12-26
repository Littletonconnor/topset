import Contracts
import Foundation
import Testing

@testable import Programs

@Suite("A program day in one week")
struct DayWeekTests {
    private let squat = Prescription(
        slotKey: "lower.1", exerciseID: "back-squat", sets: 4, reps: WireRange(min: 4, max: 6), target: .load(lb: 250))
    private let curl = Prescription(
        slotKey: "lower.2", exerciseID: "lying-leg-curl", sets: 3, reps: WireRange(min: 10, max: 12), target: .rpe)

    private var day: ProgramDay {
        ProgramDay(dayKey: "lower", name: "Lower", weekday: .wed, prescriptions: [squat, curl])
    }

    @Test("a lift from a missed day joins as a row that says where it came from")
    func joined() throws {
        let missed = ProgramDay(
            dayKey: "upper", name: "Upper", weekday: .tue,
            prescriptions: [
                Prescription(
                    slotKey: "upper.1", exerciseID: "barbell-bench-press", sets: 4, reps: WireRange(min: 5, max: 5),
                    target: .rpe)
            ])
        let week = DayWeek(
            day: day, deload: nil, changes: [.addFromDay(dayKey: "upper", slotKey: "upper.1", sets: 2)], days: [missed])
        let row = try #require(week.rows.last)
        #expect(row.id == "upper.1")
        #expect(row.shown.sets == 2)
        #expect(row.change == "From Tuesday")
        #expect(week.running.count == day.prescriptions.count + 1)
    }

    @Test("a row's line carries sets, effort and rest, and the weight stands apart only when the plan sets one")
    func rowText() {
        var squat = squat
        squat.rpe = WireRange(min: 7, max: 8)
        squat.restSeconds = 150
        #expect(DayExerciseRow.line(squat) == "4 × 4–6 @ 7–8 · 2:30 rest")
        #expect(DayExerciseRow.weight(squat) == "250 lb")
        squat.target = .percentOfE1RM(75)
        #expect(DayExerciseRow.line(squat) == "4 × 4–6 @ 7–8 · 75% of your max · 2:30 rest")
        #expect(DayExerciseRow.weight(squat) == nil)
        #expect(DayExerciseRow.weight(curl) == nil)
    }

    @Test("with no changes the week runs the plan")
    func asPlanned() {
        let week = DayWeek(day: day, deload: nil, changes: [])
        #expect(week.isAsPlanned)
        #expect(week.whole == nil)
        #expect(week.running.map(\.shown) == [squat, curl])
    }

    @Test("a swap shows the new exercise, starting from its own history, with no line about the old one")
    func swap() throws {
        let week = DayWeek(
            day: day, deload: nil, changes: [.swapExercise(slotKey: "lower.1", exerciseID: "front-squat")],
            opening: ProgramDay(
                dayKey: "lower", name: "Lower", weekday: .wed,
                prescriptions: [
                    Prescription(
                        slotKey: "lower.1", exerciseID: "front-squat", sets: 4, reps: WireRange(min: 4, max: 6),
                        target: .load(lb: 185))
                ]))
        let row = try #require(week.rows.first)
        #expect(row.shown.exerciseID == "front-squat")
        #expect(row.shown.target == .load(lb: 185))
        #expect(row.planned.exerciseID == "back-squat")
        #expect(row.change == nil)
        #expect(row.isChanged)
        #expect(!week.isAsPlanned)
    }

    @Test("a week ahead shows the load its workout opens with, not the one first written")
    func opening() throws {
        var next = day
        next.prescriptions[0].target = .load(lb: 235)
        let week = DayWeek(day: day, deload: nil, changes: [], opening: next)
        #expect(try #require(week.rows.first).shown.target == .load(lb: 235))
        #expect(try #require(week.rows.first).planned.target == .load(lb: 250))
        #expect(week.isAsPlanned)
    }

    @Test("a lift a max day adds shows as joined, and one it leaves out shows as skipped")
    func maxDay() throws {
        var next = day
        next.prescriptions.removeLast()
        next.prescriptions.insert(
            Prescription(
                slotKey: "max-day-deadlift.1", exerciseID: "deadlift", sets: 4, reps: WireRange(min: 5, max: 5),
                target: .percentOfE1RM(75, maxLb: 405)), at: 0)
        let week = DayWeek(day: day, deload: nil, changes: [], opening: next)
        #expect(week.rows.map(\.shown.exerciseID) == ["deadlift", squat.exerciseID, curl.exerciseID])
        #expect(week.rows.map(\.joined) == [true, false, false])
        #expect(week.rows.map(\.skipped) == [false, false, true])
    }

    @Test("a swap with no history leaves the weight to the target effort")
    func swapNoHistory() throws {
        let week = DayWeek(
            day: day, deload: nil, changes: [.swapExercise(slotKey: "lower.1", exerciseID: "front-squat")])
        #expect(try #require(week.rows.first).shown.target == .rpe)
    }

    @Test("sets and load changes stack, in the order they were made")
    func stacked() throws {
        let week = DayWeek(
            day: day, deload: nil,
            changes: [.changeSets(slotKey: "lower.1", delta: -1), .scaleLoad(slotKey: "lower.1", pct: -10)])
        let row = try #require(week.rows.first)
        #expect(row.shown.sets == 3)
        #expect(row.shown.target == .load(lb: 225))
        #expect(row.change == "Was 4 sets at 250 lb")
        #expect(week.rows.last?.isChanged == false)
    }

    @Test("a new weight names the one the workout would have opened with, not the one first written")
    func wasOpening() throws {
        var (before, now) = (day, day)
        before.prescriptions[0].target = .load(lb: 275)
        now.prescriptions[0].target = .load(lb: 250)
        let week = DayWeek(
            day: day, deload: nil, changes: [.setLoad(slotKey: "lower.1", loadLb: 250)], opening: now, before: before)
        #expect(try #require(week.rows.first).change == "Was 275 lb")
        let lighterDay = DayWeek(day: day, deload: nil, changes: [.scaleLoad(slotKey: nil, pct: -10)])
        #expect(lighterDay.rows.map(\.change) == ["Was 250 lb", nil])
        #expect(!lighterDay.isAsPlanned)
    }

    @Test("a lighter day with no slot key changes every exercise")
    func wholeDayLighter() {
        let week = DayWeek(day: day, deload: nil, changes: [.changeSets(slotKey: nil, delta: -1)])
        #expect(week.rows.map(\.shown.sets) == [3, 2])
    }

    @Test("a skipped exercise stays listed but leaves the session")
    func skipped() {
        let week = DayWeek(day: day, deload: nil, changes: [.skipExercise(slotKey: "lower.2")])
        #expect(week.rows.count == 2)
        #expect(week.rows.last?.skipped == true)
        #expect(week.running.map(\.id) == ["lower.1"])
    }

    @Test("a rest day runs nothing; a moved day keeps its exercises and says where it went")
    func wholeDay() throws {
        let rest = DayWeek(day: day, deload: nil, changes: [.skipDay])
        #expect(rest.whole == .rest)
        #expect(rest.running.isEmpty)
        let moved = DayWeek(day: day, deload: nil, changes: [.moveDay(to: "2026-12-18")])
        guard case .moved(let date) = moved.whole else {
            Issue.record("expected a moved day")
            return
        }
        #expect(Calendar.current.component(.day, from: date) == 18)
        #expect(moved.running.count == 2)
    }

    @Test("this week's changes apply on top of a deload")
    func onDeload() throws {
        let week = DayWeek(
            day: day, deload: PlanDeload(weeks: [4]), changes: [.changeSets(slotKey: "lower.1", delta: -1)])
        #expect(try #require(week.rows.first).shown.sets == 2)
        #expect(try #require(week.rows.first).planned.sets == 3)
    }
}
