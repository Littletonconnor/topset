import DesignSystem
import Foundation
import Store
import Testing

@testable import Contracts
@testable import Friends

@MainActor
@Suite("Challenges with several friends")
struct RaceSeveralTests {
    private let monday = "2026-12-21"
    private let today = "2026-12-24"

    /// Someone in an all cardio challenge, with their minutes.
    private func member(
        _ id: String, _ name: String, _ state: ChallengeMemberRecord.State = .joined, minutes: Double? = nil
    ) -> ChallengeMemberRecord {
        ChallengeMemberRecord(
            athleteID: id, displayName: name, me: id == "me", state: state, score: minutes, gainPct: nil, level: nil,
            trained: nil, planned: nil)
    }

    private func race(
        _ members: [ChallengeMemberRecord], state: ChallengeRecord.State = .running
    ) -> Race? {
        var challenge = ChallengeRecord(
            id: "chl_1", kind: .minutes, exerciseID: nil, startsOn: monday, endsOn: "2026-12-27", state: state,
            invitedBy: "maya", canPause: false, members: members)
        challenge.several = true
        let tab = FriendsTabRecord(
            people: [
                FriendRecord(athleteID: "me", displayName: "Sam", me: true, friendsSince: nil, week: nil),
                FriendRecord(
                    athleteID: "maya", displayName: "Maya Okafor", me: false, friendsSince: .distantPast, week: nil),
            ], latest: [], strength: [])
        return Race(challenge, week: FriendsWeek(tab: tab, own: OwnWeek(), monday: monday), today: today)
    }

    private var four: [ChallengeMemberRecord] {
        [
            member("me", "Sam", minutes: 95), member("jo", "Jo P.", minutes: 60),
            member("maya", "Maya Okafor", minutes: 140), member("theo", "Theo L.", .invited),
        ]
    }

    @Test("it is on with whoever said yes, led by who started it, and the rest are waited for")
    func members() throws {
        let race = try #require(race(four))
        #expect(race.stage == .on && race.several)
        #expect(race.friend.id == "maya")
        #expect(race.sides.map(\.id) == ["me", "maya", "jo"])
        #expect(race.waiting.map(\.id) == ["theo"])
        #expect(Set((race.sides + race.waiting).map(\.color)).count == 4, "a friend's friend has their own colour")
        #expect(race.gap == 45.0 / 140, "from whoever is closest")
    }

    @Test("everyone has a place, level people share one, and it is said once")
    func places() throws {
        var race = try #require(race(four))
        #expect(RaceText.standing(race) == "You’re 2nd of 3")
        #expect(RaceText.title(race, today: today) == "You’re 2nd of 3")
        #expect(RaceText.detail(race, today: today) == "All cardio with Maya and Jo · 3 days left")
        let rows = RaceStandings.rows(race.sides, waiting: race.waiting, kind: .minutes)
        #expect(rows.map(\.place) == [1, 2, 3, nil])
        #expect(rows.map(\.detail) == ["140 min", "95 min", "60 min", "Hasn’t answered"])
        #expect(RacePeople.spoken(rows[1]) == "2nd, You, 95 min")
        race.friend.minutes = 95
        #expect(RaceText.standing(race) == "You’re tied for 1st of 3")
        race.more[0].minutes = 95
        #expect(RaceText.standing(race) == "You’re all level")
    }

    @Test("with one friend left in it, it reads as one between two")
    func two() throws {
        let race = try #require(race([member("me", "Sam", minutes: 95), member("maya", "Maya Okafor", minutes: 70)]))
        #expect(race.several)
        #expect(RaceText.standing(race) == "You’re 25 min ahead")
    }

    @Test("an invite says who else was asked, and what each has answered")
    func invite() throws {
        let asked = [
            member("me", "Sam", .invited), member("maya", "Maya Okafor"), member("jo", "Jo P.", .invited),
            member("theo", "Theo L."),
        ]
        let race = try #require(race(asked, state: .invited))
        #expect(race.stage == .asked)
        #expect(RaceText.headline(race).hasPrefix("Maya challenged you, Jo"))
        #expect(RaceText.answers(race).map(\.detail) == ["Started it", "Hasn’t answered", "Is in"])
        #expect(RaceText.invite(race, today: today).hasSuffix("It’s already on."))
        var fresh = race
        fresh.more[1].isIn = false
        #expect(RaceText.invite(fresh, today: today).hasSuffix("It starts with the first yes."))
    }

    @Test("three names at most, then how many")
    func names() {
        #expect(RaceText.who(["Maya", "Jo"]) == "Maya and Jo")
        #expect(RaceText.who(["Maya", "Jo", "Theo", "Ana"]) == "4 friends")
        #expect(RaceText.challenge(["Maya"]) == "Challenge Maya")
        #expect(RaceText.challenge(["Maya", "Jo", "Theo"]) == "Challenge 3 friends")
    }

    @Test("one lift is picked from what everyone trains")
    func lifts() {
        let lift = { (id: String, canRace: Bool) in
            SharedLiftRecord(exerciseID: id, mine: nil, theirs: nil, canRace: canRace)
        }
        let maya = [lift("back-squat", true), lift("deadlift", true), lift("barbell-row", false)]
        let jo = [lift("deadlift", true), lift("back-squat", false), lift("barbell-row", true)]
        #expect(Race.lifts([maya, jo]).map(\.exerciseID) == ["deadlift"])
        #expect(Race.lifts([maya]).map(\.exerciseID) == ["back-squat", "deadlift"])
        #expect(Race.lifts([maya, []]).isEmpty)
    }

    private func result(_ outcome: ChallengeOutcome, _ scores: [(String, Double, ChallengeOutcome)]) -> RaceResult? {
        var record = ChallengeResultRecord(
            challengeID: "chl_1", kind: .minutes, exerciseID: nil, from: monday, to: "2026-12-27", outcome: outcome,
            trophies: [],
            members: scores.map { name, score, outcome in
                ResultMemberRecord(
                    athleteID: name == "Sam" ? "me" : name, displayName: name, me: name == "Sam", score: score,
                    outcome: outcome)
            })
        record.several = true
        return RaceResult(record, past: [record], colors: [:])
    }

    @Test("a result says who won, everyone level at the top together, and the lifter's place")
    func results() throws {
        let lost = try #require(result(.lost, [("Maya", 140, .won), ("Sam", 95, .lost), ("Jo", 60, .lost)]))
        #expect(lost.title == "Maya won" && lost.detail == "You came 2nd of 3")
        #expect(lost.wins == nil, "it is nobody's record against one friend")
        #expect(RaceResult.again(lost.others, of: lost.others) == "Challenge everyone again")
        #expect(RaceResult.again([lost.friend], of: lost.others) == "Challenge Maya again")
        let shared = try #require(result(.won, [("Maya", 95, .won), ("Sam", 95, .won), ("Jo", 60, .lost)]))
        #expect(shared.title == "You and Maya won" && shared.detail == "1st of 3")
        let none = try #require(result(.tied, [("Maya", 0, .tied), ("Sam", 0, .tied), ("Jo", 0, .tied)]))
        #expect(none.title == "It’s a tie" && none.detail == "All 3 of you finished level")
    }
}
