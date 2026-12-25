import Foundation
import Testing

@testable import Contracts
@testable import Friends

@MainActor
@Suite("How a game ended")
struct GameTextResultsTests {
    private func result(_ kind: ChallengeResultRecord.Kind, _ outcome: ChallengeOutcome) -> ChallengeResultRecord {
        let theirs: ChallengeOutcome = kind == .sun || kind == .relay ? outcome : outcome == .won ? .lost : .won
        return ChallengeResultRecord(
            challengeID: "chl_1", kind: kind, exerciseID: nil, from: "2026-12-14", to: "2026-12-20", outcome: outcome,
            trophies: [],
            members: [
                ResultMemberRecord(athleteID: "me", displayName: "Sam", me: true, score: 1, outcome: outcome),
                ResultMemberRecord(athleteID: "jo", displayName: "Jo Park", me: false, score: 0, outcome: theirs),
            ])
    }

    @Test("a result says how the game ended, and one won together is nobody's win over the other")
    func results() throws {
        #expect(GameText.title(result(.ball, .won)) == "Jo held the ball")
        #expect(GameText.title(result(.ball, .lost)) == "You held the ball")
        #expect(GameText.title(result(.bingo, .lost)) == "Jo won")
        #expect(GameText.title(result(.relay, .won)) == "You finished the relay")
        let sun = result(.sun, .won)
        let page = try #require(RaceResult(sun, past: [sun], colors: [:]))
        #expect(page.title == "You kept the sun up" && page.detail == "Keep the sun up with Jo" && page.wins == nil)
        let miles = result(.miles, .won)
        #expect(RaceResult(miles, past: [miles, sun], colors: [:])?.wins == "Your first win against Jo")
    }
}
