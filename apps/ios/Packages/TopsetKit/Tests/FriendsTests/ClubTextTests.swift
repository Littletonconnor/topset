import Foundation
import Testing
import Training

@testable import Contracts
@testable import Friends

@Suite("Club text")
struct ClubTextTests {
    private func club(metres: Double, goal: Double, state: ClubRecord.State = .joined) -> ClubRecord {
        ClubRecord(
            id: "clb_1", name: "Dawn milers", state: state, invitedBy: state == .invited ? "Ana Ruiz" : nil,
            canEditGoal: true, month: "2026-12", goalM: goal, metres: metres,
            members: [
                ClubMemberRecord(
                    athleteID: "ath_1", displayName: "Ana Ruiz", me: true, friend: false, state: .joined,
                    metres: metres),
                ClubMemberRecord(
                    athleteID: "ath_2", displayName: "Ben C.", me: false, friend: false, state: .invited,
                    metres: 0),
            ], months: [])
    }

    @Test("the month reads as distance against the goal, in the lifter's unit")
    func month() {
        let mile = 1609.344
        let dawn = club(metres: 12.4 * mile, goal: 40 * mile)
        #expect(ClubText.month(dawn, unit: .pounds) == "12.4 of 40 mi this month")
        #expect(ClubText.toGo(dawn, unit: .pounds) == "27.6 mi to go")
        #expect(ClubText.toGo(club(metres: 50_000, goal: 40_000), unit: .kilograms) == "Reached")
        #expect(ClubText.fill(club(metres: 50_000, goal: 40_000)) == 1)
        #expect(ClubText.month(club(metres: 5_000, goal: 20_000), unit: .kilograms) == "5 of 20 km this month")
    }

    @Test("an invite names who sent it, and the invited aren't counted as people")
    func invite() {
        let invited = club(metres: 0, goal: 1, state: .invited)
        #expect(ClubText.invite(invited) == "Ana invited you")
        #expect(ClubText.people(invited) == "1 person")
        #expect(ClubText.row(ClubsRecord(clubs: [invited])) == "1 invite")
    }
}
