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

    @Test("the Friends row fits one club, several clubs, and none")
    func row() {
        let mile = 1609.344
        let dawn = club(metres: 12.4 * mile, goal: 40 * mile)
        var other = dawn
        other.id = "clb_2"
        #expect(ClubText.row(ClubsRecord.empty) == "Run a monthly miles goal together")
        #expect(ClubText.row(ClubsRecord(clubs: [dawn]), unit: .pounds) == "Dawn milers · 12.4 of 40 mi")
        #expect(ClubText.row(ClubsRecord(clubs: [dawn, other])) == "2 clubs")
        let invited = club(metres: 0, goal: 1, state: .invited)
        #expect(ClubText.row(ClubsRecord(clubs: [dawn, other, invited])) == "2 clubs · 1 invite")
    }

    @Test("Invite friends shows who is in, waiting, or said not now, and who can be asked again")
    func inviteStates() {
        func member(_ state: ClubMemberRecord.State, again: Bool = false) -> ClubMemberRecord {
            ClubMemberRecord(
                athleteID: "ath_3", displayName: "Cal D.", me: false, friend: true, state: state,
                canInviteAgain: again, metres: 0)
        }
        #expect(ClubText.inviteState(nil) == nil)
        #expect(ClubText.inviteState(member(.joined)) == "In")
        #expect(ClubText.inviteState(member(.invited)) == "Waiting")
        #expect(ClubText.inviteState(member(.declined, again: false)) == "Not now")
        #expect(ClubText.inviteState(member(.declined, again: true)) == nil)
        #expect(ClubText.askAgain(member(.declined, again: true)) == "Said not now · you can ask once more")
        #expect(ClubText.seats(club(metres: 0, goal: 1), adding: 2) == "4 of 30 people")
    }

    @Test("each member's usual month reads in whole units")
    func usualMonth() {
        var ana = club(metres: 0, goal: 1).members[0]
        #expect(ClubText.usualMonth(ana, unit: .kilograms) == "New to running")
        ana.usualM = 17_600
        #expect(ClubText.usualMonth(ana, unit: .kilograms) == "18 km a month")
    }

    @Test("the goal pad types whole numbers up to 9,999 and starts over after a suggestion")
    func goalEntry() {
        var entry = ClubGoalEntry(value: 48)
        entry.type(5)
        #expect(entry.value == 5)
        entry.type(2)
        #expect(entry.value == 52)
        entry.delete()
        #expect(entry.value == 5)
        entry.pick(40)
        entry.type(1)
        #expect(entry.value == 1)
        var big = ClubGoalEntry(value: 999)
        big.delete()
        big.type(9)
        big.type(9)
        #expect(big.value == 9_999)
        big.type(9)
        #expect(big.value == 9_999)
        #expect(ClubGoalEntry(metres: 40 * 1609.344, unit: .pounds).value == 40)
        #expect(ClubGoalEntry(value: 50).metres(unit: .kilograms) == 50_000)
    }
}
