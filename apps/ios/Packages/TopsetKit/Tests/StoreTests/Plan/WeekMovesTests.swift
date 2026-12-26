import Contracts
import Foundation
import Testing

@testable import Store

@Suite("Where a week's workouts can go")
struct WeekMovesTests {
    private let calendar = Calendar.current

    /// December 2026: the program's week 1 runs Monday 14 to Sunday 20.
    private func date(_ day: Int) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: 9)) ?? .distantPast
    }

    private static func lift(_ key: String, _ id: String, sets: Int = 3) -> Prescription {
        Prescription(slotKey: key, exerciseID: id, sets: sets, reps: WireRange(min: 6, max: 8), target: .rpe)
    }

    private static func upper(_ key: String, on weekday: Weekday) -> ProgramDay {
        ProgramDay(
            dayKey: key, name: key == "a" ? "Upper A" : "Upper B", weekday: weekday,
            prescriptions: key == "a"
                ? [
                    lift("a.1", "barbell-bench-press", sets: 4), lift("a.2", "barbell-row"),
                    lift("a.3", "overhead-press"),
                ]
                : [
                    lift("b.1", "incline-barbell-bench-press"), lift("b.2", "lat-pulldown"),
                    lift("b.3", "dumbbell-curl"),
                ])
    }

    private static func lower(_ key: String, on weekday: Weekday) -> ProgramDay {
        ProgramDay(
            dayKey: key, name: "Lower", weekday: weekday,
            prescriptions: [lift("\(key).1", "back-squat"), lift("\(key).2", "seated-leg-curl")])
    }

    /// Monday Lower, Tuesday Upper A, Thursday Lower, Friday Upper B.
    private static let split = [
        lower("l1", on: .mon), upper("a", on: .tue), lower("l2", on: .thu), upper("b", on: .fri),
    ]

    private func moves(
        _ days: [ProgramDay] = split, done: [(String, Int)] = [("l1", 14)], today: Int, limit: Int? = nil
    ) throws -> WeekMoves {
        let program = try #require(ProgramCalendar(startedOn: "2026-12-14", weeks: 2))
        let log = ProgramLog(
            programID: "prg",
            logged: done.map { LoggedDay(date: date($0.1), programID: "prg", dayKey: $0.0, name: $0.0) })
        return try #require(
            WeekMoves(.init(days: days, calendar: program, changes: [], log: log), now: date(today), limit: limit))
    }

    private func midnight(_ day: Int) -> Date { calendar.startOfDay(for: date(day)) }

    @Test("a day gone by without a workout is missed; one done early or late isn't")
    func missed() throws {
        #expect(try moves(today: 15).missed.isEmpty)
        #expect(try moves(today: 16).missed.map(\.day.dayKey) == ["a"])
        #expect(try moves(done: [("l1", 14), ("a", 16)], today: 17).missed.isEmpty)
        #expect(try moves(done: [], today: 16).missed.map(\.day.dayKey) == ["l1", "a"])
    }

    @Test("moves to today when the days beside it train other muscles")
    func movesToday() throws {
        let week = try moves(today: 16)
        #expect(week.bestMove(for: Self.split[1]) == midnight(16))
        #expect(week.best(for: Self.split[1]) == .move(to: midnight(16)))
    }

    @Test("passes over a free day next to the same muscles, and one already trained on")
    func passesOver() throws {
        // Saturday follows Friday's Upper B; Sunday comes before next week's Lower.
        let week = try moves(done: [("l1", 14), ("l2", 17)], today: 18)
        #expect(week.freeDates == [midnight(19), midnight(20)])
        #expect(week.bestMove(for: Self.split[1]) == midnight(20))
        #expect(week.neighbour(of: midnight(19), training: Self.split[1])?.dayKey == "b")
        let busy = try moves(done: [("l1", 14), ("other", 16)], today: 16)
        #expect(!busy.freeDates.contains(midnight(16)))
    }

    /// Full body Monday, Wednesday and Friday: every free day sits beside one.
    private static let fullBody = [("a", Weekday.mon), ("b", .wed), ("c", .fri)].map { key, weekday in
        ProgramDay(
            dayKey: key, name: "Full Body \(key.uppercased())", weekday: weekday,
            prescriptions: [
                lift("\(key).1", key == "a" ? "back-squat" : "leg-press"),
                lift("\(key).2", key == "a" ? "barbell-bench-press" : "dumbbell-bench-press"),
                lift("\(key).3", "barbell-row"),
            ])
    }

    @Test("with no day to move to, its first two lifts join the next workout at two sets each")
    func joins() throws {
        let week = try moves(Self.fullBody, done: [], today: 15)
        #expect(week.bestMove(for: Self.fullBody[0]) == nil)
        let join = try #require(week.bestJoin(for: Self.fullBody[0]))
        #expect(join.day.dayKey == "b")
        #expect(join.lifts.map(\.slotKey) == ["a.1", "a.2"])
        #expect(join.lifts.map(\.sets) == [2, 2])
        #expect(join.extraMinutes >= 5)
    }

    @Test("nothing when the next workout is full or the week is over")
    func nothing() throws {
        let day = Self.fullBody[0]
        #expect(try moves(Self.fullBody, done: [], today: 15, limit: 20).best(for: day) == nil)
        let friday = Self.fullBody[2]
        let sunday = try moves(Self.fullBody, done: [("a", 14), ("b", 16)], today: 20)
        // Sunday sits beside next Monday's full body, and no workout is left to join.
        #expect(sunday.best(for: friday) == nil)
        #expect(sunday.choices(for: friday).map(\.id) == ["move", "skip"])
    }

    @Test("lifts the next workout already has don't join it twice")
    func noDoubles() throws {
        // Wednesday and Friday hold the same three lifts.
        let same = try moves(Self.fullBody, done: [("a", 14)], today: 17)
        #expect(same.joins(for: Self.fullBody[1]).isEmpty)
        var friday = Self.fullBody[2]
        friday.prescriptions.removeFirst()
        let shorter = try moves([Self.fullBody[0], Self.fullBody[1], friday], done: [("a", 14)], today: 17)
        #expect(shorter.joins(for: Self.fullBody[1]).first?.lifts.map(\.slotKey) == ["b.1"])
    }

    @Test("the choices lead with the best one and end with leaving it out")
    func choices() throws {
        let week = try moves(today: 16)
        let choices = week.choices(for: Self.split[1])
        #expect(choices.map(\.id) == ["move", "join", "skip"])
        let missed = MissedDay(
            day: Self.split[1], date: week.today, today: week.today, choices: choices, week: week.pegs)
        #expect(MissedText.reason(missed) == "Today is free, so it still fits this week.")
        #expect(MissedText.change(choices[0], of: missed) == "Upper A moves to today")
        #expect(MissedText.effect(choices[0], of: missed) == "At least a full day before Upper B")
        #expect(MissedText.why(choices[1], of: missed) == "If today doesn’t work for you")
        // Both Lowers, one done and one to come. The missed Upper A stands on no day.
        #expect(week.pegs.compactMap(\.name) == ["Lower", "Lower", "Upper B"])
        #expect(MissedText.choice(choices[0].fix, today: week.today) == "Move it to today")
        #expect(MissedText.choice(choices[2].fix, today: week.today) == "Skip it")
    }

    @Test(
        "a stack is named in a word its column holds",
        arguments: [
            ("Upper A", "Upper"), ("Push", "Push"), ("Day 1", "Day 1"), ("Full Body C", "Full Body"),
            ("Chest and triceps", "Chest"),
        ])
    func labels(name: String, label: String) {
        #expect(MissedText.label(name) == label)
    }

    @Test("a program on any days has nothing to miss")
    func anyDays() throws {
        let days = Self.split.map { ProgramDay(dayKey: $0.dayKey, name: $0.name, weekday: nil, prescriptions: []) }
        let program = try #require(ProgramCalendar(startedOn: "2026-12-14", weeks: 2))
        let log = ProgramLog(programID: "prg", logged: [])
        #expect(
            WeekMoves(.init(days: days, calendar: program, changes: [], log: log), now: date(16), limit: nil) == nil)
    }
}
