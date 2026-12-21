import Foundation
import Store
import Testing

@testable import Contracts
@testable import Friends

@Suite("Challenge result page text")
struct ChallengeRevealTextTests {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC") ?? .current
        calendar.locale = Locale(identifier: "en_US")
        return calendar
    }

    private func result(
        _ kind: ChallengeResultRecord.Kind, outcome: ChallengeOutcome, to: String = "2026-12-20"
    ) -> ChallengeResultRecord {
        ChallengeResultRecord(
            challengeID: "chl_1", kind: kind, exerciseID: nil, from: "2026-12-14", to: to, outcome: outcome,
            trophies: outcome == .won ? [.weekWon] : [],
            members: [
                ResultMemberRecord(
                    athleteID: "ath_alex", displayName: "Alex Kim", me: false, score: 225,
                    outcome: outcome == .won ? .lost : .won, trained: 3, planned: 4,
                    days: ["2026-12-14", "2026-12-16", "2026-12-18"]),
                ResultMemberRecord(
                    athleteID: "ath_me", displayName: "Sam Lee", me: true, score: 300, outcome: outcome,
                    trained: 4, planned: 4, days: ["2026-12-14", "2026-12-15", "2026-12-17", "2026-12-19"]),
            ])
    }

    @Test("the reader's line comes first, with days trained of planned and each day of the week")
    func ownLineFirst() {
        let text = ChallengeRevealText(result(.week, outcome: .won), calendar: calendar)
        #expect(text.headline == "You won the week, 300 to 225")
        #expect(text.lines.map(\.name) == ["You", "Alex"])
        #expect(text.lines.first?.score == "4 of 4 days · 300 points")
        #expect(text.lines.first?.days == [true, true, false, true, false, true, false])
        #expect(text.lines.last?.days == [true, false, true, false, true, false, false])
        #expect(text.letters == ["M", "T", "W", "T", "F", "S", "S"])
        #expect(text.kicker.hasPrefix("Workouts duel with Alex · "))
        #expect(text.won)
    }

    @Test("past a week there are no discs, and a goal reached is not a win over anyone")
    func longChallenge() {
        let text = ChallengeRevealText(result(.goal, outcome: .won, to: "2026-12-31"), calendar: calendar)
        #expect(text.lines.allSatisfy { $0.days == nil })
        #expect(text.letters.isEmpty)
        #expect(!text.won)
    }

    @Test("the share card shows the reader's score and calls everyone else a friend")
    func share() {
        let lost = ChallengeRevealText(result(.week, outcome: .lost), calendar: calendar)
        #expect(lost.share.kind == .challenge)
        #expect(lost.share.kicker == "Played")
        #expect(lost.share.title == "Workouts duel with a friend")
        #expect(lost.share.headline == "4 of 4 days · 300 points")
        #expect(!lost.share.title.contains("Alex"))
    }
}
