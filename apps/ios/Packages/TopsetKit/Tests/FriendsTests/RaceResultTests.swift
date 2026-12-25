import DesignSystem
import Foundation
import Store
import Testing

@testable import Contracts
@testable import Friends

@MainActor
@Suite("A challenge's result")
struct RaceResultTests {
    private func record(
        _ kind: ChallengeResultRecord.Kind, _ outcome: ChallengeOutcome, to: String = "2026-12-20",
        mine: Double = 8000
    ) -> ChallengeResultRecord {
        var me = ResultMemberRecord(athleteID: "me", displayName: "Sam", me: true, score: 0, outcome: outcome)
        var jo = ResultMemberRecord(athleteID: "jo", displayName: "Jo Park", me: false, score: 0, outcome: .lost)
        (me.trained, me.planned, me.metres) = (4, 3, mine)
        (jo.trained, jo.planned, jo.metres) = (3, 4, 5000)
        return ChallengeResultRecord(
            challengeID: "chl_\(to)", kind: kind, exerciseID: nil, from: "2026-12-14", to: to, outcome: outcome,
            trophies: [], members: [me, jo])
    }

    @Test("says who won and by how much, and that it is the first")
    func distance() throws {
        let won = record(.miles, .won)
        let result = try #require(RaceResult(won, past: [won], colors: [:]))
        #expect(result.title == "You won")
        #expect(result.detail == "by \(FriendsText.distance(3000))")
        #expect(result.wins == "Your first win against Jo")
    }

    @Test("a win too close to show in tenths never says by 0")
    func close() throws {
        let won = record(.miles, .won, mine: 5010)
        let result = try #require(RaceResult(won, past: [won], colors: [:]))
        #expect(result.detail.hasPrefix("by less than 0.1 "))
    }

    @Test("all cardio is won by minutes")
    func minutes() throws {
        var won = record(.minutes, .won)
        (won.members[0].score, won.members[1].score) = (95, 70)
        let result = try #require(RaceResult(won, past: [won], colors: [:]))
        #expect(result.kind == .minutes)
        #expect(result.detail == "by 25 min")
    }

    @Test("counts the winner's wins over every kind, up to this one")
    func wins() throws {
        let lost = record(.week, .lost)
        let past = [record(.miles, .lost, to: "2026-12-27"), lost, record(.miles, .lost, to: "2026-12-06")]
        let result = try #require(RaceResult(lost, past: past, colors: [:]))
        #expect(result.title == "Jo won")
        #expect(result.detail == "You 3 of 3, Jo 3 of 4", "days past the plan don't count")
        #expect(result.wins == "Jo has won 2 against you")
    }

    @Test("a first loss says whose win it is")
    func firstLoss() throws {
        let lost = record(.week, .lost)
        #expect(try #require(RaceResult(lost, past: [lost], colors: [:])).wins == "Jo’s first win against you")
    }

    @Test("a tie has no wins, and only challenges between two people have a page")
    func others() {
        let tie = record(.miles, .tied, mine: 5000)
        #expect(RaceResult(tie, past: [tie], colors: [:])?.wins == nil)
        let goal = record(.goal, .won)
        #expect(RaceResult(goal, past: [goal], colors: [:]) == nil)
    }

    @Test("a tug of war is told in sets, and both plans done in full is a tie worth saying")
    func tug() throws {
        var record = record(.week, .won)
        (record.members[0].sets, record.members[0].plannedSets) = (55, 52)
        (record.members[1].sets, record.members[1].plannedSets) = (41, 45)
        let result = try #require(RaceResult(record, past: [record], colors: [:]))
        #expect(result.title == "You won")
        #expect(result.detail == "You 52 of 52 sets, Jo 41 of 45")
        record.outcome = .tied
        #expect(RaceResult(record, past: [], colors: [:])?.title == "You both finished your plans")
    }

    @Test("one lift is told in percent, never a weight")
    func lift() throws {
        var record = record(.duel, .won)
        record.members[0].gainPct = 3.2
        record.members[1].gainPct = 1.9
        let result = try #require(RaceResult(record, past: [record], colors: [:]))
        #expect(result.kind == .lift)
        #expect(result.detail == "You +3.2%, Jo +1.9%")
    }

    @Test("two sides are told by what each did, and go again as they were")
    func sides() throws {
        var record = record(.week, .won)
        record.several = true
        record.members[0].side = 0
        record.members[1].side = 1
        var maya = ResultMemberRecord(athleteID: "maya", displayName: "Maya", me: false, score: 0, outcome: .won)
        (maya.trained, maya.planned, maya.side) = (2, 2, 0)
        record.members.append(maya)
        let result = try #require(RaceResult(record, past: [record], colors: [:]))
        #expect(result.hasTeams)
        #expect(result.title == "You and Maya won")
        #expect(result.detail == "Your side did 100% of its plans, theirs 75%")
    }
}
