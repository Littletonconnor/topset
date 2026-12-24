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
            WeightGoal(way, startLb: 200, advanced: false, at: start), days: days(count, weekly: weekly),
            at: day(count - 1))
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

    @Test("on pace, each week's average is on the trail and Today stays quiet")
    func onPace() {
        let read = Self.read(.gain, weekly: 0.5)
        #expect(read.weeks.count == 4)
        #expect(read.isOnTrail)
        #expect(!read.isOff)
        #expect(!read.asks(at: Self.day(27)))
        #expect(abs(read.flagLb - 206) < 0.01)
        let words = WeightGoalText.progress(read)
        #expect(words.lead == "Up 0.5 lb a week, right on the trail.")
        #expect(words.detail == "The flag is 206 lb.")
    }

    @Test("gaining too fast gets one fix, and either answer quiets it")
    func tooFast() throws {
        let read = Self.read(.gain, weekly: 1.4)
        #expect(read.asks(at: Self.day(27)))
        #expect(WeightGoalText.off(read) == "You’re gaining too fast")
        #expect(WeightGoalText.proof(read) == "Up 1.4 lb a week for 3 weeks")
        #expect(WeightGoalText.fix(read).title == "Eat about 450 calories less a day")
        #expect(WeightGoalText.fix(read).detail == "Aim to gain 0.5 lb a week")

        let defaults = try freshDefaults()
        read.goal.save(defaults)
        WeightGoal.answer(isHappy: false, defaults: defaults, at: Self.day(27))
        let answered = try #require(WeightGoal.read(defaults))
        #expect(answered.isQuiet(at: Self.day(40)))
        #expect(!answered.isQuiet(at: Self.day(41)))
        WeightGoal.answer(isHappy: true, defaults: defaults, at: Self.day(41))
        #expect(try #require(WeightGoal.read(defaults)).isQuiet(at: Self.day(80)))
    }

    @Test("a week in, the pace is still to come")
    func early() {
        let read = Self.read(.lose, weekly: -4, count: 10)
        #expect(read.pace == nil)
        #expect(!read.isOff)
        #expect(WeightGoalText.progress(read).detail.hasPrefix("Weigh in a few mornings a week"))
    }

    @Test("weigh-ins that stopped say nothing about eating now")
    func stale() {
        let goal = WeightGoal(.gain, startLb: 200, advanced: false, at: Self.start)
        #expect(!WeightTrailRead(goal, days: Self.days(28, weekly: 1.4), at: Self.day(45)).isOff)
    }

    @Test("a first week's water moves the trail, not the verdict")
    func water() {
        var days = Self.days(28, from: 196, weekly: -1.2)
        for index in 0..<7 { days[index].value = 200 - Double(index) * 0.5 }
        let goal = WeightGoal(.lose, startLb: 200, advanced: false, at: Self.start)
        let read = WeightTrailRead(goal, days: days, at: Self.day(27))
        #expect(read.isOnTrail)
        #expect(read.pace?.verdict == .on)
        #expect(read.line(0) < 197)
    }

    @Test(
        "each way off the pace has its own words",
        arguments: [
            (BodyDirection.gain, -0.7, "You’re losing weight", "more"), (.gain, 0, "You’re not gaining yet", "more"),
            (.hold, 1, "Your weight is going up", "less"), (.hold, -1, "Your weight is dropping", "more"),
            (.lose, -3, "You’re losing too fast", "more"), (.lose, -0.3, "You’re losing slowly", "less"),
            (.lose, 0, "You’re not losing yet", "less"),
        ])
    func words(way: BodyDirection, weekly: Double, title: String, fix: String) {
        let read = Self.read(way, weekly: weekly)
        #expect(read.isOff)
        #expect(WeightGoalText.off(read) == title)
        #expect(WeightGoalText.fix(read).title.hasSuffix("calories \(fix) a day"))
        #expect(!WeightGoalText.lead(read).contains("0 lb a week"))
    }

    @Test("twelve weeks on, it says what changed and asks what's next")
    func done() {
        let read = Self.read(.gain, weekly: 0.5, count: 90)
        #expect(read.goal.isDone(at: Self.day(89)))
        #expect(read.asks(at: Self.day(89)))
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
    }
}
