import Contracts
import Testing

@testable import Friends

@Suite("What automatic challenges say")
struct AutomaticTextTests {
    private typealias Sample = AutomaticSample
    private let sunday = "2026-12-27"

    private func standing(_ kind: Automatic.Kind, _ now: [Sample.Standing]) -> String {
        AutomaticText.standing(Sample.automatic(kind, now))
    }

    @Test("says how far the next one up is, in what it counts")
    func behind() {
        #expect(
            standing(.miles, [Sample.stood("Maya Okafor", 1, 14_810), Sample.stood("Sam", 2, 10_950)])
                == "2.4 mi behind Maya")
        #expect(standing(.minutes, [Sample.stood("Maya", 1, 120), Sample.stood("Sam", 2, 95)]) == "25 min behind Maya")
        #expect(
            standing(.fastestMile, [Sample.stood("Maya", 1, 430), Sample.stood("Sam", 2, 442)])
                == "12 sec behind Maya")
        #expect(
            standing(.newBests, [Sample.stood("Riley", 1, 3), Sample.stood("Sam", 2, 1), Sample.stood("Jo", 3, 0)])
                == "2 new bests behind Riley")
        #expect(
            standing(
                .plan, [Sample.stood("Maya", 1, 30, planned: 40), Sample.stood("Sam", 2, 20, planned: 40)])
                == "You’re 2nd of 2")
    }

    @Test("says who leads, who is tied and how to go first")
    func others() {
        #expect(standing(.miles, [Sample.stood("Sam", 1, 9000), Sample.stood("Maya", 2, 1000)]) == "You’re first of 2")
        #expect(
            standing(.miles, [Sample.stood("Sam", 1, 9000), Sample.stood("Maya", nil, nil)])
                == "You’re out in front")
        #expect(
            standing(.newBests, [Sample.stood("Sam", 1, 2), Sample.stood("Maya", 1, 2)]) == "You and Maya are tied")
        #expect(
            standing(.newBests, [Sample.stood("Maya", 1, 2), Sample.stood("Sam", nil, nil)])
                == "Maya leads with 2 new bests")
        #expect(
            standing(.miles, [Sample.stood("Maya", nil, nil), Sample.stood("Sam", nil, nil)]) == "Go first this week")
        #expect(standing(.newBests, [Sample.stood("Sam", 1, 0), Sample.stood("Maya", 1, 0)]) == "Go first this month")
    }

    @Test("a distance that reads the same is a tie, never 0 mi behind")
    func close() {
        #expect(
            standing(.miles, [Sample.stood("Maya", 1, 5010), Sample.stood("Sam", 2, 5000)]) == "You and Maya are tied")
    }

    @Test("its first day says a new one starts and who won the last")
    func monday() {
        let now = [Sample.stood("Maya", nil, nil), Sample.stood("Sam", nil, nil)]
        let last = [Sample.stood("Maya", 1, 21_250), Sample.stood("Sam", 2, 19_320)]
        let miles = Sample.automatic(.miles, now, last: last)
        #expect(AutomaticText.title(miles, today: "2026-12-21") == "A new week starts today")
        #expect(AutomaticText.detail(miles, today: "2026-12-21") == "Maya won last week by 1.2 mi")
        // Said once: over the title on the first day, in the panel from the second.
        #expect(AutomaticText.lastInPanel(miles, today: "2026-12-21") == nil)
        #expect(AutomaticText.lastInPanel(miles, today: sunday) == "Maya won last week by 1.2 mi")
        #expect(AutomaticText.title(miles, today: sunday) == "Go first this week")
        #expect(AutomaticText.detail(miles, today: sunday).hasPrefix("Most miles, every week · "))
        let tied = Sample.automatic(.newBests, now, last: [Sample.stood("Maya", 1, 2), Sample.stood("Sam", 1, 2)])
        #expect(AutomaticText.last(tied) == "You and Maya tied November")
        #expect(AutomaticText.last(Sample.automatic(.miles, now)) == nil)
    }

    @Test("each person's figure says what it counts")
    func figures() {
        #expect(AutomaticText.figure(Sample.stood("Sam", 1, 31, planned: 48), .plan) == "31 of 48 sets")
        #expect(AutomaticText.figure(Sample.stood("Sam", 1, 438), .fastestMile) == "7:18")
        #expect(AutomaticText.figure(Sample.stood("Sam", nil, nil), .miles) == "Not yet")
        var once = Sample.stood("Sam", 2, 1)
        once.weeksWon = 1
        #expect(
            AutomaticText.spoken(once, .newBests) == "2nd, You, 1 new best, 1 week won")
    }

    @Test("a row says what counts until it runs, and how many are on")
    func rows() {
        var off = Sample.challenge(.miles, [])
        (off.on, off.now) = (false, nil)
        #expect(AutomaticText.row(Automatic(challenge: off, colors: [:]), today: sunday) == "Walks and runs")
        #expect(AutomaticText.howMany(.off) == "Off")
        #expect(AutomaticText.howMany(AutomaticChallengesRecord.off.setting(.plan, on: true, startsOn: nil)) == "1 on")
    }

    @Test("a month won says how it was won")
    func wins() {
        let miles = AutomaticChallengesRecord.Win(kind: .miles, month: "2027-01-01", weeksWon: 3, weeks: 4)
        #expect(AutomaticText.title(miles) == "You won January")
        #expect(AutomaticText.detail(miles) == "Most miles, 3 weeks of 4")
        let mile = AutomaticChallengesRecord.Win(kind: .fastestMile, month: "2027-01-01", score: 438)
        #expect(AutomaticText.detail(mile) == "Fastest mile, 7:18")
    }
}
