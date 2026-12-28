import Contracts
import Foundation
import SwiftData
import Testing
import Training

@testable import Store

@MainActor
@Suite("Demo seeds: sleep, runs and a week to change nothing")
struct DemoSeedHabitsTests {
    private func review(_ seed: String) throws -> WeeklyCheckIn {
        let container = try TopsetStore.makeContainer(inMemory: true)
        let context = container.mainContext
        // Midday: from Sunday evening the week just ending is the one due, and the demo's story is in the one before.
        let now = Calendar.iso.startOfDay(for: .now).addingTimeInterval(12 * 3600)
        DemoSeed.apply(seed, to: context, now: now)
        let defaults = try #require(UserDefaults(suiteName: "\(seed)-\(UUID().uuidString)"))
        return try #require(CheckInBuilder(context: context, defaults: defaults).due(at: now))
    }

    @Test("short-sleep says to sleep more, with the nights and an earlier bedtime")
    func shortSleep() throws {
        let review = try review("short-sleep")
        let advice = try #require(review.advice)
        #expect(advice.answer.kind == .shortSleep)
        #expect(advice.answer.exerciseId == "back-squat")
        #expect(CoachText.title(advice.answer) == "Sleep more")
        #expect(
            CoachText.lead(advice.answer, proof: review.proof)
                == "Back Squat is stuck at 235 × 6, and you’ve slept an hour less for 2 weeks.")
        guard case .sleepEarlier(let bedtime) = advice.fix.step else {
            Issue.record("not a bedtime")
            return
        }
        #expect(bedtime.wake == 6 * 60 + 30)
        #expect(bedtime.earlier == 75)
        #expect(review.proof?.nights.count == 14)
        #expect(review.proof?.nights.allSatisfy { $0 != nil } == true)
        #expect(CoachText.cleared(advice.answer, in: review).map(\.title) == ["Lifting", "Runs", "Weight"])
    }

    @Test("more-runs says to do fewer leg sets, with six weeks of miles")
    func moreRuns() throws {
        let review = try review("more-runs")
        let advice = try #require(review.advice)
        #expect(advice.answer.kind == .moreCardio)
        #expect(
            CoachText.lead(advice.answer, proof: review.proof)
                == "Back Squat is stuck at 235 × 6, and your runs went from 12 miles a week to 21.")
        #expect(
            review.proof?.weeks.map { CoachText.number($0.amount, .metres) } == ["12", "12", "12", "12", "21", "21"])
        #expect(CoachText.cleared(advice.answer, in: review).map(\.title) == ["Lifting", "Sleep", "Weight"])
        #expect(CoachText.button(advice) == "Change my leg days")
    }

    @Test("taking fewer leg sets cuts both leg days to two sets this week, and Undo puts them back")
    func takesLegSets() throws {
        let container = try TopsetStore.makeContainer(inMemory: true)
        let context = container.mainContext
        // Monday morning, with both leg days still to do.
        let monday = try #require(Calendar.iso.dateInterval(of: .weekOfYear, for: .now)?.start)
        let now = monday.addingTimeInterval(6 * 3600)
        DemoSeed.apply("more-runs", to: context, now: now)
        let defaults = try #require(UserDefaults(suiteName: "legs-\(UUID().uuidString)"))
        let builder = CheckInBuilder(context: context, defaults: defaults)
        let review = try #require(builder.due(at: now))
        let advice = try #require(review.advice)
        #expect(advice.fix.days.map(\.name) == ["Lower A", "Lower B"])
        #expect(CoachText.fix(advice).detail == "Same weights, on Lower A and Lower B")
        let book = ProgramBook(context: context)
        #expect(book.take(advice, from: review, defaults: defaults, at: now))
        let program = try #require(book.activeProgram())
        let legs = try #require(program.current?.plan.days.first)
        let week = review.week + 1
        let sets = { book.sessionPlan(legs, in: program, week: week).slots.map(\.prescription.sets) }
        #expect(sets() == [2, 2, 2])
        let taken = try #require(book.fixTaken(programID: program.id, week: review.week, defaults: defaults))
        #expect(book.canUndo(taken))
        #expect(CoachMemory.read(defaults).declined(programID: program.id, at: now) == ["more_cardio"])
        book.undo(taken, defaults: defaults, at: now)
        #expect(sets() == [3, 3, 3])
    }

    @Test("all-good says to change nothing")
    func allGood() throws {
        let review = try review("all-good")
        #expect(review.advice == nil)
        #expect(review.suggestion == nil)
        let steady = try #require(review.steady)
        #expect(steady.exerciseId == "back-squat")
        #expect(review.gains.contains { $0.exerciseID == "back-squat" })
        #expect(WeekText.headline(review) == "\(review.gains.count) lifts went up")
    }
}
