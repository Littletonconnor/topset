import Foundation
import Testing

@testable import Contracts
@testable import Friends

@Suite("A trophy's story")
struct TrophyStoryTextTests {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC") ?? .current
        return calendar
    }

    private func week(to: String, trophies: [TrophyKind]) -> ChallengeResultRecord {
        ChallengeResultRecord(
            challengeID: "chl_\(to)", kind: .week, exerciseID: nil, from: "2026-11-30", to: to, outcome: .won,
            trophies: trophies,
            members: [
                ResultMemberRecord(athleteID: "ath_me", displayName: "Sam", me: true, score: 300, outcome: .won),
                ResultMemberRecord(athleteID: "ath_a", displayName: "Alex Kim", me: false, score: 200, outcome: .lost),
            ])
    }

    @Test("lists each win newest first, and the first when every win is on the phone")
    func wins() {
        let past = [
            week(to: "2026-12-06", trophies: [.weekWon]), week(to: "2026-12-13", trophies: []),
            week(to: "2026-12-20", trophies: [.planKept, .weekWon]),
        ]
        let story = TrophyStoryText(kind: .weekWon, count: 2, past: past, calendar: calendar)
        #expect(story.title == "Workouts challenge won")
        #expect(story.line.hasPrefix("2 times · first on "))
        #expect(story.wins.map(\.id) == [past[2].id, past[0].id])
        #expect(story.wins.first?.what == "Challenge with Alex")
        #expect(story.wins.first?.score == "300 points")
    }

    @Test("with wins older than the phone keeps, it gives the count alone")
    func older() {
        let story = TrophyStoryText(
            kind: .weekWon, count: 5, past: [week(to: "2026-12-20", trophies: [.weekWon])], calendar: calendar)
        #expect(story.line == "5 times")
        #expect(story.wins.count == 1)
    }

    @Test("the case lists every trophy once, showing up first")
    func order() {
        #expect(Set(ChallengeText.trophyOrder) == Set(TrophyKind.allCases))
        #expect(ChallengeText.trophyOrder.count == TrophyKind.allCases.count)
        #expect(ChallengeText.trophyOrder.first == .planKept)
    }
}
