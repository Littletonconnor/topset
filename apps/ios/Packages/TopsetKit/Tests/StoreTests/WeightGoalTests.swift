import Contracts
import Foundation
import SwiftData
import Testing
import Training

@testable import Store

@MainActor
@Suite("Gaining, holding or losing weight")
struct WeightGoalTests {
    /// Mid-morning, so a day either way stays the same day in any time zone near it.
    private static let start = Calendar.current.startOfDay(for: Date(timeIntervalSince1970: 1_796_000_000))
        .addingTimeInterval(9 * 3_600)
    private static func day(_ count: Int) -> Date {
        Calendar.current.date(byAdding: .day, value: count, to: start) ?? start
    }

    /// A weigh-in every morning from the start, `weekly` pounds apart each week.
    private static func days(_ count: Int, from pounds: Double = 200, weekly: Double) -> [BodyQuery.Day] {
        (0..<count).map { index in
            let date = day(index)
            return BodyQuery.Day(
                localDate: LocalDate.string(for: date), value: pounds + weekly * Double(index) / 7, measuredAt: date,
                isManual: true, externalID: "\(index)")
        }
    }

    private static func read(_ way: BodyDirection, weekly: Double, count: Int = 28) -> WeightTrailRead {
        WeightTrailRead(
            WeightGoal(way, startLb: 200, advanced: false, at: start), days: days(count, weekly: weekly))
    }

    private func freshDefaults() throws -> UserDefaults {
        let name = "weight-goal-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: name))
        defaults.removePersistentDomain(forName: name)
        return defaults
    }

    @Test("losing weight is never offered under 18")
    func minors() {
        let year = Calendar.iso.component(.year, from: Self.start)
        #expect(WeightGoal.choices(birthYear: year - 17, at: Self.start) == [.gain, .hold])
        #expect(WeightGoal.choices(birthYear: year - 18, at: Self.start) == [.gain, .hold])
        #expect(WeightGoal.choices(birthYear: year - 19, at: Self.start) == [.gain, .hold, .lose])
        #expect(WeightGoal.choices(birthYear: nil, at: Self.start) == [.gain, .hold, .lose])
    }

    @Test("on pace, each week's average is on the line")
    func onPace() {
        let read = Self.read(.gain, weekly: 0.5)
        #expect(read.weeks.count == 4)
        #expect(read.isOnTrail)
        #expect(abs(read.flagLb - 206) < 0.01)
        let words = WeightGoalText.progress(read)
        #expect(words.lead == "Up 0.5 lb a week, right on pace.")
        #expect(words.detail == "Your goal is 206 lb.")
    }

    @Test(
        "off the pace, it says how fast and where the goal is, and nothing about what to do",
        arguments: [
            (BodyDirection.gain, 1.4, "Up 1.4 lb a week."), (.hold, -1, "Down 1 lb a week."),
            (.lose, 0, "Holding steady."),
        ])
    func off(way: BodyDirection, weekly: Double, lead: String) {
        let words = WeightGoalText.progress(Self.read(way, weekly: weekly))
        #expect(words.lead == lead)
        #expect(words.detail.hasPrefix("Your goal is "))
    }

    @Test("a week in, the pace is still to come")
    func early() {
        let read = Self.read(.lose, weekly: -4, count: 10)
        #expect(read.pace == nil)
        #expect(WeightGoalText.progress(read).detail.hasPrefix("Weigh in a few mornings a week"))
    }

    @Test("a first week's water moves the trail, not the verdict")
    func water() {
        var days = Self.days(28, from: 196, weekly: -1.2)
        for index in 0..<7 { days[index].value = 200 - Double(index) * 0.5 }
        let goal = WeightGoal(.lose, startLb: 200, advanced: false, at: Self.start)
        let read = WeightTrailRead(goal, days: days)
        #expect(read.isOnTrail)
        #expect(read.pace?.verdict == .on)
        #expect(read.line(0) < 197)
    }

    @Test("twelve weeks on, it says what changed and asks what's next")
    func done() {
        let read = Self.read(.gain, weekly: 0.5, count: 90)
        #expect(read.goal.isDone(at: Self.day(89)))
        #expect(read.weeks.count == 12)
        #expect(WeightGoalText.done(read).title.hasPrefix("You gained 5."))
    }

    @Test("Today offers it to a lifter who weighs in, once")
    func offer() throws {
        let container = try TopsetStore.makeContainer(inMemory: true)
        let context = container.mainContext
        let defaults = try freshDefaults()
        #expect(WeightAsk.read(context, defaults: defaults, at: Self.day(10)) == nil)
        #expect(WeightGoal.start(.gain, in: context, defaults: defaults, at: Self.day(10)) == nil)
        for index in 7..<10 { BodyLog(context: context).record(.bodyweightLb, value: 180, at: Self.day(index)) }
        #expect(WeightAsk.read(context, defaults: defaults, at: Self.day(10)) == .offer)
        WeightAsk.markOffered(defaults: defaults)
        #expect(WeightAsk.read(context, defaults: defaults, at: Self.day(10)) == nil)
        let goal = try #require(WeightGoal.start(.gain, in: context, defaults: defaults, at: Self.day(10)))
        #expect(goal.startLb == 180)
        #expect(WeightAsk.read(context, defaults: defaults, at: Self.day(11)) == nil)
        // Off its pace, Today stays quiet until the twelve weeks are over.
        for index in 11..<40 {
            BodyLog(context: context).record(.bodyweightLb, value: 180 + Double(index - 10), at: Self.day(index))
        }
        #expect(WeightAsk.read(context, defaults: defaults, at: Self.day(40)) == nil)
        let read = try #require(WeightTrailRead.current(in: context, defaults: defaults, at: Self.day(95)))
        #expect(WeightAsk.read(context, defaults: defaults, at: Self.day(95)) == .done(read))
    }
}
