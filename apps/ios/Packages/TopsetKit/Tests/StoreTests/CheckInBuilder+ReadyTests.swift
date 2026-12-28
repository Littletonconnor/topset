import Contracts
import Foundation
import SwiftData
import Testing
import Training

@testable import Store

extension ProgramBookTests {
    /// A finished workout with one set of a lift in it.
    private func train(_ lift: String, _ load: Double, at date: Date, on program: Program? = nil) throws {
        let log = WorkoutLog(context: container.mainContext)
        let workout = log.start(at: date)
        workout.programID = program?.id
        let entry = log.add(try #require(Catalog.exercise(lift)), to: workout, for: nil)
        for set in entry.orderedSets.filter({ $0.type != .warmup }).prefix(1) {
            log.update(set, loadLb: load, reps: 5)
            log.log(set, via: .row, restSeconds: 0, at: date)
        }
        _ = log.finish(workout, at: date.addingTimeInterval(1_800))
    }

    private func builder(_ defaults: UserDefaults) -> CheckInBuilder {
        CheckInBuilder(context: container.mainContext, defaults: defaults)
    }

    @Test("a week is ready once its last planned workout is done, and Today offers it until it is opened")
    func weekReadyEarly() throws {
        let defaults = try freshDefaults()
        let program = book.start(Self.sixWeeks, startOn: Self.day(-7), at: Self.day(-8))
        let planned = try #require(program.current?.plan.days.count)
        for day in 0..<planned {
            #expect(builder(defaults).newestDone(of: program, at: Self.day(day)) == 1)
            try train("back-squat", 200, at: Self.day(day), on: program)
        }
        let now = Self.day(planned - 1).addingTimeInterval(3_600)
        #expect(builder(defaults).newestDone(of: program, at: now) == 2)
        #expect(builder(defaults).hasJustEnded(at: now))
        let due = try #require(builder(defaults).due(at: now))
        #expect(due.week == 2)
        #expect(due.isLatest)
        #expect(!due.isNextUnderWay)
        book.markRead(due, defaults: defaults, at: now)
        #expect(builder(defaults).due(at: now) == nil)
        #expect(!builder(defaults).hasJustEnded(at: now))
        #expect(builder(defaults).latest(at: now)?.week == 2)
    }

    @Test("a week with a workout missed is ready at 6 PM on its last day, when its notification comes")
    func weekReadyInTheEvening() throws {
        let defaults = try freshDefaults()
        var plan = Self.sixWeeks
        // More days than are trained below.
        plan.days = (1...3).map { index in
            var day = plan.days[0]
            day.dayKey = ""
            day.name = "Day \(index)"
            day.weekday = nil
            return day
        }
        let program = book.start(plan, startOn: Self.day(-7), at: Self.day(-8))
        try train("back-squat", 200, at: Self.day(-5), on: program)
        let evening = try #require(CheckInBuilder.evening(of: Self.day(6)))
        let before = evening.addingTimeInterval(-60)
        #expect(builder(defaults).ending(at: Self.day(1)) == nil)
        try train("back-squat", 210, at: Self.day(1), on: program)
        #expect(builder(defaults).newestDone(of: program, at: before) == 1)
        let ending = try #require(builder(defaults).ending(at: before))
        #expect(ending.at == evening)
        #expect(WeekText.news(ending.week) == "1 of 3 workouts, and Back Squat went up")
        #expect(builder(defaults).newestDone(of: program, at: evening) == 2)
        #expect(builder(defaults).ending(at: evening) == nil)
    }

    @Test("with no program the calendar week is ready on Sunday evening, with something to show")
    func looseWeek() throws {
        let defaults = try freshDefaults()
        let monday = try #require(Calendar.iso.dateInterval(of: .weekOfYear, for: Self.day(0))?.start)
        let day = { (offset: Double) in monday.addingTimeInterval(offset * 86_400 + 12 * 3_600) }
        try train("barbell-bench-press", 135, at: day(-6))
        #expect(builder(defaults).due(at: day(0)) == nil)
        try train("barbell-bench-press", 140, at: day(1))
        #expect(builder(defaults).due(at: day(2)) == nil)
        let ending = try #require(builder(defaults).ending(at: day(2)))
        #expect(ending.week.gains.map(\.exerciseID) == ["barbell-bench-press"])
        let week = try #require(builder(defaults).due(at: day(7)))
        #expect(!week.hasProgram)
        #expect(week.daysDone == 1)
        #expect(WeekText.headline(week) == "1 lift went up")
        book.markRead(week, defaults: defaults, at: day(7))
        #expect(builder(defaults).due(at: day(7)) == nil)
    }
}
