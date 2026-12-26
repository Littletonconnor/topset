import Testing

@testable import Training

@Suite("Runs that tire the legs")
struct TiringRunsTests {
    /// 27 December 2026 is a Sunday.
    private static let sunday = "2026-12-27"

    private static func run(_ daysAgo: Int, minutes: Double, _ effort: CardioEffort? = nil) -> TiringRuns.Run {
        TiringRuns.Run(
            localDate: LocalDay.adding(-daysAgo, to: sunday), seconds: minutes * 60, effort: effort)
    }

    /// Half an hour on Tuesdays and Thursdays, `long` minutes on Sundays, for four weeks.
    private static func month(long: Double = 80, sundays: [Int] = [0, 7, 14, 21]) -> [TiringRuns.Run] {
        [3, 5, 10, 12, 17, 19, 24, 26].map { run($0, minutes: 30) } + sundays.map { run($0, minutes: long) }
    }

    @Test("long is an hour or more")
    func hour() {
        let runs = TiringRuns([], today: Self.sunday)
        #expect(runs.isTiring(Self.run(0, minutes: 60)))
        #expect(!runs.isTiring(Self.run(0, minutes: 59)))
    }

    @Test("an hour isn't long for a lifter who runs an hour most days")
    func usual() {
        let runs = TiringRuns((0..<8).map { Self.run($0 * 2, minutes: 60) }, today: Self.sunday)
        #expect(!runs.isTiring(Self.run(0, minutes: 70)))
        #expect(runs.isTiring(Self.run(0, minutes: 75)))
    }

    @Test("a lifter who only runs long still runs long")
    func onlyLong() {
        let runs = TiringRuns([0, 7, 14, 21].map { Self.run($0, minutes: 90) }, today: Self.sunday)
        #expect(runs.isTiring(Self.run(0, minutes: 90)))
        #expect(runs.isUsualLongDay(Self.sunday))
    }

    @Test("one long and one short run a week: the long one still counts")
    func twoRunsAWeek() {
        let short = [3, 10, 17, 24].map { Self.run($0, minutes: 30) }
        let runs = TiringRuns(short + [0, 7, 14, 21, 28].map { Self.run($0, minutes: 80) }, today: Self.sunday)
        #expect(runs.isUsualLongDay(Self.sunday))
    }

    @Test("half an hour counts when it was hard, never when it was easy or shorter")
    func hard() {
        let runs = TiringRuns([], today: Self.sunday)
        #expect(runs.isTiring(Self.run(0, minutes: 30, .hard)))
        #expect(runs.isTiring(Self.run(0, minutes: 30, .allOut)))
        #expect(!runs.isTiring(Self.run(0, minutes: 30, .moderate)))
        #expect(!runs.isTiring(Self.run(0, minutes: 29, .allOut)))
    }

    @Test("legs are tired that day and the day after, and fresh two days on")
    func tired() {
        let runs = TiringRuns([Self.run(0, minutes: 80)], today: Self.sunday)
        #expect(runs.isTired(on: Self.sunday))
        #expect(runs.isTired(on: "2026-12-28"))
        #expect(!runs.isTired(on: "2026-12-29"))
    }

    @Test("a long run on three of the last four Sundays keeps the day before the next one clear too")
    func habit() {
        let runs = TiringRuns(Self.month(sundays: [0, 7, 21]), today: Self.sunday)
        #expect(runs.longRuns(onDayOf: "2027-01-03") == 3)
        #expect(runs.isUsualLongDay("2027-01-03"))
        #expect(["2027-01-02", "2027-01-03", "2027-01-04"].allSatisfy(runs.isTired))
        #expect(!runs.isTired(on: "2027-01-01"))
        // Sundays gone by are what was run, not what usually is.
        #expect(!runs.isUsualLongDay("2026-12-13"))
        #expect(!TiringRuns(Self.month(sundays: [0, 7]), today: Self.sunday).isUsualLongDay("2027-01-03"))
    }

    @Test("a Sunday not run yet counts the four before it")
    func beforeTheRun() {
        let runs = TiringRuns(Self.month(sundays: [7, 14, 28]), today: Self.sunday)
        #expect(runs.longRuns(onDayOf: Self.sunday) == 3)
        #expect(runs.isTired(on: Self.sunday))
    }
}
