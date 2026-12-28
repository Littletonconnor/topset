import Contracts
import DesignSystem
import Testing

@testable import Friends

/// Challenges that start themselves, built short for a test.
enum AutomaticSample {
    typealias Standing = AutomaticChallengesRecord.Standing

    static func stood(_ name: String, _ place: Int?, _ score: Double?, planned: Int? = nil) -> Standing {
        Standing(
            athleteID: name, displayName: name, me: name == "Sam", place: place, score: score, planned: planned)
    }

    static func challenge(
        _ kind: Automatic.Kind, _ now: [Standing], last: [Standing]? = nil
    ) -> AutomaticChallengesRecord.Challenge {
        let weekly = AutomaticChallengesRecord.off[kind]?.every == .week
        return AutomaticChallengesRecord.Challenge(
            kind: kind, every: weekly ? .week : .month, on: true, answered: true, startsOn: "2026-12-01",
            now: .init(
                from: weekly ? "2026-12-21" : "2026-12-01", to: weekly ? "2026-12-27" : "2026-12-31", standings: now),
            last: last.map {
                .init(
                    from: weekly ? "2026-12-14" : "2026-11-01", to: weekly ? "2026-12-20" : "2026-11-30", standings: $0)
            })
    }

    static func automatic(_ kind: Automatic.Kind, _ now: [Standing], last: [Standing]? = nil) -> Automatic {
        Automatic(challenge: challenge(kind, now, last: last), colors: [:])
    }
}

@Suite("Automatic challenges as drawn")
struct AutomaticTests {
    private typealias Sample = AutomaticSample

    @Test("the closest one comes first, and one with nobody else in it isn't shown")
    func closest() {
        let record = AutomaticChallengesRecord(challenges: [
            Sample.challenge(.plan, [Sample.stood("Sam", 1, 10, planned: 20)]),
            Sample.challenge(.miles, [Sample.stood("Maya", 1, 9000), Sample.stood("Sam", 2, 3000)]),
            Sample.challenge(.fastestMile, [Sample.stood("Maya", 1, 430), Sample.stood("Sam", 2, 440)]),
            Sample.challenge(.newBests, [Sample.stood("Maya", 1, 3), Sample.stood("Sam", nil, nil)]),
        ])
        #expect(Automatic.running(record, colors: [:]).map(\.kind) == [.fastestMile, .miles, .newBests])
    }

    @Test("the rival is the next one up, or the next one down for whoever leads")
    func rival() {
        let three = [Sample.stood("Maya", 1, 9000), Sample.stood("Sam", 2, 8000), Sample.stood("Jo", 3, 7000)]
        #expect(Sample.automatic(.miles, three).rival?.displayName == "Maya")
        let leading = [Sample.stood("Sam", 1, 9000), Sample.stood("Maya", 2, 8000), Sample.stood("Jo", 3, 7000)]
        #expect(Sample.automatic(.miles, leading).rival?.displayName == "Maya")
    }

    @Test("a plan is drawn by the share of it done, whatever its size, with the lifter first")
    func plan() {
        let sides = Sample.automatic(
            .plan, [Sample.stood("Maya", 1, 15, planned: 20), Sample.stood("Sam", 2, 24, planned: 48)]
        ).sides
        #expect(sides.map(\.id) == ["Sam", "Maya"])
        #expect(sides.map(\.metres) == [500, 750])
    }

    @Test("each kind gives its picture what it draws")
    func pictures() {
        func mine(_ kind: Automatic.Kind, _ score: Double) -> Race.Side? {
            Sample.automatic(kind, [Sample.stood("Sam", 1, score)]).sides.first
        }
        #expect(mine(.miles, 5000)?.metres == 5000)
        #expect(mine(.minutes, 95)?.minutes == 95)
        #expect(mine(.fastestMile, 438)?.best == 438)
        #expect(mine(.newBests, 4)?.gain == 2)
    }

    @Test("a picture keeps the lifter and the best ten others however many are in it")
    func crowd() {
        let others = (1...20).map { Sample.stood("Friend \($0)", $0, Double(30 - $0) * 1000) }
        let sides = Sample.automatic(.miles, others + [Sample.stood("Sam", 21, 100)]).pictured
        #expect(sides.count == 11)
        #expect(sides.first?.me == true)
        #expect(sides.last?.id == "Friend 10")
    }
}
