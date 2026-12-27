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

    @Test("lists each win newest first, with who it was against and the day")
    func wins() {
        let past = [
            week(to: "2026-12-06", trophies: [.weekWon]), week(to: "2026-12-13", trophies: []),
            week(to: "2026-12-20", trophies: [.planKept, .weekWon]),
        ]
        let story = TrophyStoryText(kind: .weekWon, count: 2, past: past, calendar: calendar)
        #expect(story.title == "Tug of war")
        #expect(story.line == "Won twice")
        #expect(story.wins.map(\.id) == [past[2].id, past[0].id])
        #expect(story.wins.first?.what == "Beat Alex")
        #expect(story.wins.first?.day == "Dec 20")
    }

    @Test("counts wins older than the phone keeps")
    func older() {
        let story = TrophyStoryText(
            kind: .weekWon, count: 5, past: [week(to: "2026-12-20", trophies: [.weekWon])], calendar: calendar)
        #expect(story.line == "Won 5 times")
        #expect(story.wins.count == 1)
    }

    @Test("a trophy given along the way is earned, and says which challenge it came from")
    func alongTheWay() {
        let story = TrophyStoryText(
            kind: .planKept, count: 1, past: [week(to: "2026-12-20", trophies: [.planKept])], calendar: calendar)
        #expect(story.title == "Plan kept")
        #expect(story.line == "Earned once")
        #expect(story.wins.first?.what == "Tug of war with Alex")
    }

    @Test("the case lists every trophy once, showing up first")
    func order() {
        #expect(Set(ChallengeText.trophyOrder) == Set(TrophyKind.allCases))
        #expect(ChallengeText.trophyOrder.count == TrophyKind.allCases.count)
        #expect(ChallengeText.trophyOrder.first == .planKept)
    }
}
