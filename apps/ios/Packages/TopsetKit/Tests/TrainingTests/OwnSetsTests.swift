import Testing

@testable import Training

@Suite("The number of sets that works for you")
struct OwnSetsTests {
    private static let chest = Bounds(min: 10, max: 20)
    private static let monday = "2026-06-01"

    /// Weeks on each number of sets in turn, and a bench trained twice a week that gains `perWeek` in each,
    /// a pound up one day and a pound down the next.
    private static func log(
        _ parts: [(weeks: Int, sets: Double, perWeek: Double)], swing: Double = 0.5
    ) -> (weeks: [OwnSets.Week], lift: OwnSets.Lift) {
        var weeks: [OwnSets.Week] = []
        var points: [PacePoint] = []
        var max = 200.0
        for part in parts {
            for _ in 0..<part.weeks {
                let start = LocalDay.adding(weeks.count * 7, to: monday)
                weeks.append(.init(weekOf: start, sets: part.sets))
                points.append(PacePoint(localDate: LocalDay.adding(1, to: start), e1rmLb: max + swing))
                points.append(
                    PacePoint(localDate: LocalDay.adding(4, to: start), e1rmLb: max + part.perWeek / 2 - swing))
                max += part.perWeek
            }
        }
        return (weeks, .init(exerciseID: "bench", points: points))
    }

    private static func read(_ parts: [(weeks: Int, sets: Double, perWeek: Double)]) -> OwnSets? {
        let log = log(parts)
        return OwnSets.read(.chest, weeks: log.weeks, lifts: [log.lift])
    }

    @Test("8, 12 then 16 sets: 12 gained most, so it is the one to go back to")
    func best() throws {
        let own = try #require(Self.read([(8, 8, 0.5), (8, 12, 1.5), (8, 16, 0.5)]))
        #expect(own.stretches.map(\.sets) == [8, 12, 16])
        #expect(own.stretches.map { $0.lbMonth.rounded() } == [2, 6, 2])
        let answer = try #require(own.answer(planned: 16, band: Self.chest))
        #expect(answer.verdict == .best)
        #expect(answer.stretch.sets == 12)
        // On it already: nothing to say.
        #expect(own.answer(planned: 12, band: Self.chest) == nil)
    }

    @Test("four more sets for the same gain: fewer are enough")
    func enough() throws {
        let own = try #require(Self.read([(8, 10, 1.25), (8, 14, 1.25)]))
        let answer = try #require(own.answer(planned: 14, band: Self.chest))
        #expect(answer.verdict == .enough)
        #expect(answer.stretch.sets == 10)
    }

    @Test("more sets that paid off are left alone")
    func paidOff() throws {
        let own = try #require(Self.read([(8, 10, 0.75), (8, 14, 1.5)]))
        #expect(own.answer(planned: 14, band: Self.chest) == nil)
        // Back on 10, the newer 14 clearly did better.
        #expect(own.answer(planned: 10, band: Self.chest)?.stretch.sets == 14)
    }

    @Test("gains slow with time, so an older number has to win by far")
    func slowing() throws {
        let own = try #require(Self.read([(8, 12, 1.5), (8, 10, 1)]))
        #expect(own.answer(planned: 10, band: Self.chest) == nil)
    }

    @Test("a number tried twice counts by its last time")
    func twice() throws {
        let own = try #require(Self.read([(8, 12, 2), (8, 16, 0.5), (8, 12, 0.5), (8, 16, 0.5)]))
        #expect(own.answer(planned: 16, band: Self.chest)?.verdict != .best)
    }

    @Test("the same gain long ago is no reason to do fewer")
    func longAgo() throws {
        let own = try #require(Self.read([(8, 10, 1.25), (16, 17, 1.25), (8, 14, 1.25)]))
        #expect(own.answer(planned: 14, band: Self.chest) == nil)
    }

    @Test("up and down days that hide the answer say nothing")
    func noisy() throws {
        let log = Self.log([(8, 10, 1.25), (8, 14, 1.25)], swing: 9)
        let own = try #require(OwnSets.read(.chest, weeks: log.weeks, lifts: [log.lift]))
        #expect(own.answer(planned: 14, band: Self.chest) == nil)
    }

    @Test("a number under the muscle's range, or a jump past four sets, is never the answer")
    func limits() throws {
        let low = try #require(Self.read([(8, 8, 2), (8, 12, 0.25)]))
        #expect(low.answer(planned: 12, band: Self.chest) == nil)
        let jump = try #require(Self.read([(8, 18, 2), (8, 12, 0.25)]))
        #expect(jump.answer(planned: 12, band: Self.chest) == nil)
    }

    @Test("one number of sets, or four weeks on another, is too soon")
    func tooSoon() {
        #expect(Self.read([(16, 12, 1)]) == nil)
        #expect(Self.read([(8, 12, 1), (4, 16, 1)]) == nil)
    }

    @Test("a week cut short or one big week doesn't break a stretch, and a month off does")
    func gaps() {
        var weeks = Self.log([(12, 12, 1)]).weeks
        weeks[5].sets = 4
        weeks[8].sets = 17
        #expect(OwnSets.spans(weeks).map(\.weeks.count) == [10])
        let rested = weeks.enumerated().filter { !(4...7).contains($0.offset) }.map(\.element)
        #expect(OwnSets.spans(rested).isEmpty)
    }

    @Test("weeks of losing weight fast are left out")
    func losing() {
        let log = Self.log([(8, 10, 1.25), (8, 14, 0)])
        let weighIns = (0..<112).map { day in
            BodyEntry(
                localDate: LocalDay.adding(day, to: Self.monday), value: day < 56 ? 200 : 200 - Double(day - 56) / 7)
        }
        #expect(OwnSets.read(.chest, weeks: log.weeks, lifts: [log.lift]) != nil)
        #expect(OwnSets.read(.chest, weeks: log.weeks, lifts: [log.lift], weighIns: weighIns) == nil)
    }

    @Test("the lift trained through the most numbers is the one measured")
    func lift() {
        let log = Self.log([(8, 10, 1.25), (8, 14, 1.25)])
        let short = OwnSets.Lift(exerciseID: "fly", points: Array(log.lift.points.prefix(16)))
        #expect(OwnSets.read(.chest, weeks: log.weeks, lifts: [short, log.lift])?.exerciseID == "bench")
    }
}
