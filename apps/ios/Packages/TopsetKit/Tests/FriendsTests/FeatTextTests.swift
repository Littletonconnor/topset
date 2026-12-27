import DesignSystem
import Foundation
import Store
import Testing
import Training

@testable import Contracts
@testable import Friends

@MainActor
@Suite("What challenges on one thing say")
struct FeatTextTests {
    private func member(_ id: String, _ name: String, _ score: Double?) -> ChallengeMemberRecord {
        var member = ChallengeMemberRecord(athleteID: id, displayName: name, me: id == "me", state: .joined)
        member.score = score
        return member
    }

    /// On this week, with the lifter's score first.
    private func race(
        _ kind: ChallengeKind, _ scores: [Double?], _ set: (inout ChallengeRecord) -> Void = { _ in }
    ) throws -> Race {
        let names = [("me", "Sam"), ("maya", "Maya Okafor"), ("jo", "Jo Park"), ("riley", "Riley Chen")]
        var challenge = ChallengeRecord(
            id: "chl_1", kind: kind, exerciseID: nil, startsOn: LocalDate.string(for: .now),
            endsOn: LocalDate.string(for: .now.addingTimeInterval(3 * 86_400)), state: .running, invitedBy: "maya",
            canPause: true, members: zip(names, scores).map { member($0.0, $0.1, $1) })
        challenge.several = scores.count > 2
        set(&challenge)
        return try #require(Race(challenge, week: .empty))
    }

    @Test("push-ups count down to the target, and whoever is there first has won it")
    func pushUps() throws {
        let on = try race(.pushUps, [64, 51]) { $0.target = 100 }
        #expect(FeatText.headline(on) == "36 to go" && RaceText.name(on) == "First to 100 push-ups")
        #expect(FeatText.spoken(on.sides, kind: on.kind) == "You 64, Maya 51")
        #expect(FeatPicture.hasBoard(on.kind, sides: on.sides, game: on.game))
        #expect(FeatText.headline(try race(.pushUps, [104, 51]) { $0.target = 100 }) == "You got there")
        let over = try race(.pushUps, [100, 120]) {
            $0.target = 100
            $0.first = FirstThereRecord(id: "me", at: .now)
        }
        #expect(
            FeatText.headline(over) == "You got there first" && over.me.score(.pushUps) > over.friend.score(.pushUps))
        #expect(FeatText.headline(try race(.pushUps, [0, 0]) { $0.target = 100 }) == "First one there wins")
    }

    @Test("the longest hang and the fewest seconds lead, and a first go has a time to beat")
    func leads() throws {
        #expect(FeatText.headline(try race(.hang, [44, 58])) == "14 sec to catch Maya")
        #expect(FeatText.headline(try race(.hang, [130, 58])) == "You’re 1:12 ahead")
        #expect(FeatText.headline(try race(.fastestMile, [478, 462])) == "16 sec to catch Maya")
        #expect(FeatText.headline(try race(.deck, [600, 620])) == "You’re 20 sec ahead")
        #expect(FeatText.headline(try race(.deck, [nil, 860])) == "14:20 to beat")
        #expect(FeatText.headline(try race(.mostReps, [12, 9])) == "You’re 3 reps ahead")
        #expect(FeatText.headline(try race(.mostReps, [8, 9])) == "1 rep to catch Maya")
        #expect(FeatText.headline(try race(.mostReps, [9, 9])) == "You’re level")
        #expect(FeatText.headline(try race(.hang, [44, nil])) == "Maya has 0:44 to beat")
        #expect(FeatText.headline(try race(.hang, [nil, nil])) == "Longest hang wins")
    }

    @Test("a group is ranked, with nobody who hasn’t had a go ahead of someone who has")
    func ranked() throws {
        let group = try race(.fastestMile, [478, 462, nil, 500])
        #expect(FeatText.headline(group) == "You’re 2nd of 4")
        #expect(Race.placed(group.sides, kind: group.kind).map(\.side.id) == ["maya", "me", "riley", "jo"])
        #expect(!FeatPicture.hasBoard(group.kind, sides: group.sides, game: group.game))
        #expect(FeatText.figure(group.sides[2], kind: group.kind) == "No go yet")
    }

    @Test("a distance is said to the tenth in the lifter’s unit")
    func miles() throws {
        let long = DistanceUnit.long.symbol()
        let race = try race(.firstMiles, [0, 0]) {
            $0.goalM = 10 * long.metres
            $0.members[0].metres = 4 * long.metres
        }
        #expect(FeatText.headline(race) == "6 \(long.rawValue) to go")
        #expect(FeatText.name(.firstMiles, aim: RaceAim(metres: 42_195), unit: .pounds) == "First to 26.2 miles")
        #expect(FeatText.name(.firstMiles, aim: RaceAim(metres: 42_195), unit: .kilograms) == "First to 42.2 km")
    }

    @Test("a weight reads as the plates each lifter would load")
    func loads() {
        #expect(RaceAim.load(135, unit: .pounds) == "135 lb" && RaceAim.load(135, unit: .kilograms) == "60 kg")
        #expect(RaceAim.load(WeightUnit.kilograms.toPounds(100), unit: .pounds) == "225 lb")
        #expect(RaceAim.load(185, unit: .pounds) == "185 lb")
        #expect(RaceAim.loads(.kilograms).map { RaceAim.load($0, unit: .kilograms) }.first == "40 kg")
        #expect(FeatText.name(.mostReps, aim: RaceAim(loadLb: 135), unit: .kilograms) == "Most reps at 60 kg")
    }

    @Test("a result says who got there first, or who won")
    func results() throws {
        let record = { (kind: ChallengeResultRecord.Kind, mine: Double, target: Int?) in
            let me = ResultMemberRecord(athleteID: "me", displayName: "Sam", me: true, score: mine, outcome: .won)
            let maya = ResultMemberRecord(
                athleteID: "maya", displayName: "Maya", me: false, score: 88, outcome: .lost)
            var record = ChallengeResultRecord(
                challengeID: "chl_1", kind: kind, exerciseID: nil, from: "2026-12-14", to: "2026-12-20", outcome: .won,
                trophies: [], members: [me, maya])
            record.target = target
            return record
        }
        let first = record(.pushUps, 100, 100)
        let result = try #require(RaceResult(first, past: [first], colors: [:]))
        #expect(result.title == "You got there first" && result.detail == "First to 100 push-ups")
        #expect(FeatPicture.hasBoard(result.kind, sides: result.sides, game: result.game))
        let ahead = record(.pushUps, 90, 100)
        #expect(RaceResult(ahead, past: [ahead], colors: [:])?.title == "You won")
        #expect(FeatText.score(first.members[1], kind: .pushUps) == "88 push-ups")
        #expect(ChallengeText.what(first) == "First to 100 push-ups with Maya")
    }

    @Test("a go is said back as it is counted")
    func counted() {
        #expect(FeatText.counted(ChallengeGo(.add, amount: 20), kind: .pushUps) == "20 push-ups added")
        #expect(FeatText.counted(ChallengeGo(.hang, amount: 47), kind: .hang) == "0:47 hang saved")
        #expect(FeatText.counted(ChallengeGo(.deck, amount: 372), kind: .deck) == "6:12 deck saved")
    }
}
