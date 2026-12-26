import Contracts
import Foundation
import Testing
import Training

@testable import Store

@Suite("Where a leg day goes after a long run")
struct LegDayPlannerTests {
    private let calendar = Calendar.current

    /// December 2026: week 1 runs Monday 14 to Sunday 20, week 2 Monday 21 to Sunday 27.
    private func date(_ day: Int) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: 9)) ?? .distantPast
    }

    private func midnight(_ day: Int) -> Date { calendar.startOfDay(for: date(day)) }

    private static func day(_ key: String, _ weekday: Weekday?, _ lifts: [String], sets: Int = 3) -> ProgramDay {
        ProgramDay(
            dayKey: key, name: key, weekday: weekday,
            prescriptions: lifts.enumerated().map { index, id in
                Prescription(
                    slotKey: "\(key).\(index)", exerciseID: id, sets: sets, reps: WireRange(min: 6, max: 8),
                    target: .rpe)
            })
    }

    private static let squat = ["back-squat", "seated-leg-curl"]
    private static let press = ["barbell-bench-press", "barbell-row"]

    /// Lower Monday, Upper Tuesday, Lower Thursday, Upper Friday.
    private static let split = [
        day("Lower A", .mon, squat), day("Upper A", .tue, press), day("Lower B", .thu, squat),
        day("Upper B", .fri, press),
    ]

    private func run(_ day: Int, minutes: Double = 80, effort: String? = nil) -> RunSummary {
        let detail = effort.map {
            RunDetailRecord(avgBpm: nil, maxBpm: nil, elevationGainM: nil, effort: $0, splits: [])
        }
        return RunSummary(
            workoutID: "run-\(day)", exerciseID: "outdoor-run", name: "Run",
            localDate: LocalDate.string(for: date(day)), startedAt: date(day), metres: 9 * 1609.344,
            seconds: minutes * 60, detail: detail)
    }

    /// What the program's weeks have in them besides its days.
    private struct Weeks {
        var done: [(String, Int)] = []
        var changes: [DatedChange] = []
        var lighter: Set<Int> = []
    }

    private func offer(
        _ days: [ProgramDay] = split, runs ran: [RunSummary], today: Int, _ weeks: Weeks = Weeks()
    ) throws -> LegsAfterRun? {
        let program = try #require(ProgramCalendar(startedOn: "2026-12-14", weeks: 4))
        let log = ProgramLog(
            programID: "prg",
            logged: weeks.done.map { LoggedDay(date: date($0.1), programID: "prg", dayKey: $0.0, name: $0.0) })
        let runs = TiringRuns(ran.compactMap(\.tiring), today: LocalDate.string(for: date(today)))
        return LegDayPlanner(
            .init(days: days, calendar: program, changes: weeks.changes, log: log), runs: runs, ran: ran,
            lighterWeeks: weeks.lighter, now: date(today)
        ).offer()
    }

    @Test("Sunday's long run trades Monday's legs for Tuesday's upper, in the week that starts Monday")
    func swaps() throws {
        let legs = try #require(try offer(runs: [run(20)], today: 20))
        #expect(legs.day.dayKey == "Lower A")
        #expect(legs.date == midnight(21))
        #expect(legs.week == 2)
        #expect(legs.fixes == [.move(to: midnight(22), with: Self.split[1]), .fewerSets])
        #expect(LegsText.title(legs) == "Swap Monday and Tuesday?")
        #expect(LegsText.detail(legs) == "Rests your legs after 9 mi")
        #expect(legs.liftsCut == 1)
        #expect(legs.pegs[1].name == "Lower A")
        #expect(legs.pegs.first?.hasRun == true)
        #expect(legs.pegs.map(\.hasLegs) == [false, true, false, false, true, false, false])
    }

    @Test("the offer stands the morning after, and is gone the day after that")
    func morningAfter() throws {
        #expect(try offer(runs: [run(20)], today: 21)?.best == .move(to: midnight(22), with: Self.split[1]))
        #expect(try offer(runs: [run(20)], today: 22) == nil)
    }

    @Test("three long Sundays in four offer the trade every week too")
    func everyWeek() throws {
        let sundays = [6, 13, 20].map { run($0) }
        let legs = try #require(try offer(runs: sundays, today: 20))
        #expect(legs.fixes.map(\.id) == ["move", "every-week", "fewer-sets"])
        #expect(LegsText.why(legs.fixes[1], of: legs) == "You ran long on 3 of your last 4 Sundays")
    }

    @Test("legs the day before a usual long run move too, for a run still to come")
    func dayBefore() throws {
        let days = [
            Self.day("Upper A", .mon, Self.press), Self.day("Upper B", .fri, Self.press),
            Self.day("Lower", .sat, Self.squat),
        ]
        let legs = try #require(try offer(days, runs: [6, 13, 20].map { run($0) }, today: 25))
        #expect(legs.cause == .usual(on: midnight(27)))
        #expect(legs.best == .move(to: midnight(25), with: days[1]))
        #expect(LegsText.detail(legs) == "Rests your legs for Sunday’s long run")
        #expect(
            LegsText.reason(legs) == "Sunday is your long run day. Lower tomorrow would tire your legs for it.")
    }

    @Test("nothing after an easy or short run, on a done or changed leg day, or in a lighter week")
    func nothing() throws {
        #expect(try offer(runs: [run(20, minutes: 40)], today: 20) == nil)
        #expect(try offer(runs: [run(20, minutes: 40, effort: "easy")], today: 20) == nil)
        #expect(try offer(runs: [run(20)], today: 20, Weeks(lighter: [2])) == nil)
        #expect(try offer(runs: [run(21)], today: 21, Weeks(done: [("Lower A", 21)])) == nil)
        let changed = DatedChange(
            week: 2, dayKey: "Lower A", name: "Lower A", plannedOn: midnight(21), kind: .changed, summary: "",
            onlyAdds: false, reason: nil, author: nil)
        #expect(try offer(runs: [run(20)], today: 20, Weeks(changes: [changed])) == nil)
    }

    @Test("a short run called hard counts, and the row says so")
    func hard() throws {
        let legs = try #require(try offer(runs: [run(20, minutes: 40, effort: "hard")], today: 20))
        #expect(LegsText.detail(legs) == "Rests your legs after a hard 9 mi")
    }

    @Test("no trade that puts legs back to back: the nearest free day that keeps them apart")
    func freeDay() throws {
        let days = [
            Self.day("Lower A", .mon, Self.squat), Self.day("Upper", .tue, Self.press),
            Self.day("Lower B", .wed, Self.squat),
        ]
        // Tuesday would sit right before Wednesday's legs, and Thursday right after them.
        #expect(try offer(days, runs: [run(20)], today: 20)?.fixes == [.fewerSets])
        let apart = [Self.day("Lower", .mon, Self.squat), Self.day("Upper", .thu, Self.press)]
        let legs = try #require(try offer(apart, runs: [run(20)], today: 20))
        #expect(legs.best == .move(to: midnight(22), with: nil))
        #expect(LegsText.title(legs) == "Move Lower to Tuesday?")
        #expect(LegsText.button(legs.best) == "Move")
    }

    @Test("legs every day: two sets of each leg lift")
    func fullBody() throws {
        let days = [("A", Weekday.mon), ("B", .wed), ("C", .fri)].map {
            Self.day($0.0, $0.1, ["back-squat", "barbell-bench-press", "barbell-row"])
        }
        let legs = try #require(try offer(days, runs: [run(20)], today: 21))
        #expect(legs.fixes == [.fewerSets])
        #expect(LegsText.title(legs) == "Fewer leg sets today?")
        #expect(LegsText.detail(legs) == "2 a lift, after 9 mi Sunday")
        #expect(LegsAfterRun.lifts(of: legs.day).map(\.exerciseID) == ["back-squat"])
        // Two sets already: nothing left to take off.
        let small = [Self.day("A", .mon, ["back-squat", "leg-press"], sets: 2)]
        #expect(try offer(small, runs: [run(20)], today: 21)?.fixes.contains(.fewerSets) != true)
    }

    @Test("on any days the next workout without legs goes first, once a day")
    func anyDays() throws {
        let days = Self.split.map { Self.day($0.dayKey, nil, $0.prescriptions.map(\.exerciseID)) }
        let legs = try #require(try offer(days, runs: [run(20)], today: 21))
        #expect(legs.fixes == [.first(days[1]), .fewerSets])
        #expect(legs.pegs.isEmpty)
        #expect(LegsText.title(legs) == "Do Upper A first?")
        #expect(LegsText.choice(.fewerSets, of: legs) == "Keep Lower A, fewer leg sets")
        #expect(try offer(days, runs: [run(20)], today: 21, Weeks(done: [("Upper A", 21)])) == nil)
    }

    @Test("a missed leg day isn't moved onto the day after a long run")
    func missedLegs() throws {
        let program = try #require(ProgramCalendar(startedOn: "2026-12-14", weeks: 4))
        let days = [Self.day("Lower", .mon, Self.squat), Self.day("Upper", .sat, Self.press)]
        let running = WorkoutReminderPlan.Running(
            days: days, calendar: program, changes: [], log: ProgramLog(programID: "prg", logged: []))
        let runs = TiringRuns([run(15)].compactMap(\.tiring), today: LocalDate.string(for: date(16)))
        let fresh = try #require(WeekMoves(running, now: date(16), limit: nil))
        #expect(fresh.bestMove(for: days[0]) == midnight(16))
        let tired = try #require(WeekMoves(running, now: date(16), limit: nil, runs: runs))
        #expect(tired.bestMove(for: days[0]) == midnight(17))
    }
}
