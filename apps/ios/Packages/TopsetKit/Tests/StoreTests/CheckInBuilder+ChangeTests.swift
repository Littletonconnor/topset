import Contracts
import Foundation
import SwiftData
import Testing
import Training

@testable import Store

extension ProgramBookTests {
    private func builder(_ defaults: UserDefaults) -> CheckInBuilder {
        CheckInBuilder(context: container.mainContext, defaults: defaults)
    }

    private func answering(_ defaults: UserDefaults) -> ProgramBook {
        ProgramBook(context: container.mainContext, defaults: defaults)
    }

    /// The same sets on these days: three sessions with no gain is a stall.
    private func hold(_ lift: String, _ load: Double, on days: [Int]) throws {
        let log = WorkoutLog(context: container.mainContext)
        for day in days {
            let workout = log.start(at: Self.day(day))
            workout.programID = book.activeProgram()?.id
            let entry = log.add(try #require(Catalog.exercise(lift)), to: workout, for: nil)
            for set in entry.orderedSets where set.type != .warmup {
                log.update(set, loadLb: load, reps: 5)
                log.log(set, via: .row, restSeconds: 0, at: Self.day(day))
                log.rate(set, rpe: 8)
            }
            _ = log.finish(workout, at: Self.day(day))
        }
    }

    private func twoStalls() throws {
        try hold("back-squat", 225, on: [-12, -9, -6, -3])
        try hold("barbell-bench-press", 185, on: [-12, -9, -6, -3])
    }

    private func weighIn(on days: [Int]) {
        for day in days {
            BodyLog(context: container.mainContext).record(.bodyweightLb, value: 180, at: Self.day(day))
        }
    }

    private func lighter(_ week: WeeklyCheckIn?) -> EarlyDeload? {
        if case .lighter(let offer) = week?.change { offer } else { nil }
    }

    @Test("two lifts stalled in a week ask for the next one lighter, and for the one after once it is trained in")
    func weekAsksForLighter() throws {
        let defaults = try freshDefaults()
        // Two days a week, so one workout doesn't finish the week after.
        var plan = Self.sixWeeks
        var second = try #require(plan.days.first)
        second.name = "Push B"
        second.weekday = .fri
        plan.days.append(second)
        book.start(plan, startOn: Self.day(-14), at: Self.day(-15))
        try twoStalls()
        let offer = try #require(lighter(builder(defaults).due(at: Self.day(0))))
        #expect(Set(offer.exerciseIDs) == ["back-squat", "barbell-bench-press"])
        #expect(offer.week == 3 && offer.isUnderWay)
        try hold("lat-pulldown", 120, on: [1])
        let later = try #require(lighter(builder(defaults).due(at: Self.day(2))))
        #expect(later.week == 4 && !later.isUnderWay)
    }

    @Test("a week asks one thing: body weight waits while training has something to ask")
    func weekAsksOneThing() throws {
        let defaults = try freshDefaults()
        book.start(Self.sixWeeks, startOn: Self.day(-14), at: Self.day(-15))
        weighIn(on: [-5, -4, -3, -2])
        try twoStalls()
        let week = try #require(builder(defaults).due(at: Self.day(0)))
        #expect(lighter(week) != nil)
        answering(defaults).turnDown(try #require(week.change), from: week, at: Self.day(0))
        // Answered: gone from Today, and the week's page asks nothing else.
        #expect(builder(defaults).due(at: Self.day(0)) == nil)
        #expect(builder(defaults).latest(at: Self.day(0))?.change == nil)
        #expect(!defaults.bool(forKey: WeightGoal.offeredKey))
    }

    @Test("with nothing else to ask, a lifter who weighs in is asked about their weight")
    func weekAsksAboutWeight() throws {
        let defaults = try freshDefaults()
        book.start(Self.sixWeeks, startOn: Self.day(-7), at: Self.day(-8))
        try hold("back-squat", 225, on: [-5])
        weighIn(on: [-5, -4, -3, -2])
        #expect(builder(defaults).due(at: Self.day(0))?.change == .weight(.offer))
        #expect(builder(defaults).due(at: Self.day(0))?.suggestion == nil)
    }

    @Test("with no program the calendar week asks too, even when no lift went up")
    func looseWeekAsks() throws {
        let defaults = try freshDefaults()
        try twoStalls()
        let week = try #require(builder(defaults).due(at: Self.day(0)))
        #expect(!week.hasProgram)
        let offer = try #require(lighter(week))
        #expect(offer.week == nil)
        #expect(WeekChangeText.card(.lighter(offer)).other == nil)
        #expect(answering(defaults).take(.lighter(offer), from: week, at: Self.day(0))?.canUndo == false)
        #expect(builder(defaults).due(at: Self.day(0)) == nil)
    }

    @Test("six weeks of extra sets end with what they did and the way back")
    func weekAsksAboutEvenSets() throws {
        let defaults = try freshDefaults()
        var plan = try BringUpTradeTests.upperLower()
        plan.weeks = 10
        plan.deload = nil
        let program = book.start(plan, startOn: Self.day(-49), at: Self.day(-49))
        let now = try #require(program.current?.plan)
        let trade = try #require(BringUpTrade([.sideDelts], now: now, even: now, for: BringUpTradeTests.lifter()))
        book.start(
            BringUpRun(trade, programID: program.id, startedAt: Self.day(-42), starts: [:]), in: program,
            defaults: defaults)
        #expect(builder(defaults).due(at: Self.day(-1))?.change == nil)
        let week = try #require(builder(defaults).due(at: Self.day(0)))
        guard case .evenSets(let end) = week.change else {
            Issue.record("asked \(String(describing: week.change)), advice \(String(describing: week.advice))")
            return
        }
        #expect(WeekChangeText.card(.evenSets(end)).title == "Side delts, 6 weeks on")
        let taken = try #require(answering(defaults).take(.evenSets(end), from: week, at: Self.day(0)))
        #expect(BringUpRun.current(for: program, defaults: defaults) == nil)
        #expect(taken.canUndo)
        answering(defaults).undo(taken, from: week, at: Self.day(0))
        #expect(BringUpRun.current(for: program, defaults: defaults) == end.run)
        #expect(builder(defaults).latest(at: Self.day(0))?.change == .evenSets(end))
    }

    @Test("the weeks to a max day ask nothing")
    func maxDayAsksNothing() throws {
        let defaults = try freshDefaults()
        book.start(Self.sixWeeks, startOn: Self.day(-14), at: Self.day(-15))
        try twoStalls()
        MaxDayRun(day: Self.day(30), startedOn: Self.day(-2), lifts: [ProgramBookMaxDayTests.squat]).save(defaults)
        #expect(builder(defaults).due(at: Self.day(0))?.change == nil)
    }
}
