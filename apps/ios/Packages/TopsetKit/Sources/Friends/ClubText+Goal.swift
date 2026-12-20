import Contracts
import Foundation
import Training

// The goal sheet's and Invite friends' lines.
extension ClubText {
    /// "Each of you averages 11 mi a month: 44 mi together."
    static func usual(_ club: ClubRecord, unit: WeightUnit = .current) -> String {
        let people = max(1, club.members.filter { $0.state == .joined }.count)
        guard let usual = club.goalChoices?.usualM, usual > 0 else {
            return "Nobody has run yet, so these are first goals."
        }
        let each = ChallengeText.distance((usual / Double(people)).rounded(), unit: unit)
        return people == 1
            ? "You average \(each) a month."
            : "Each of you averages \(each) a month: \(ChallengeText.distance(usual, unit: unit)) together."
    }

    /// "11 mi a month" in whole units, or "New to running" for a member with no runs in the last three months.
    static func usualMonth(_ member: ClubMemberRecord, unit: WeightUnit = .current) -> String {
        guard let usual = member.usualM, usual > 0 else { return String(localized: "New to running") }
        let whole = max(1, ClubGoalEntry(metres: usual, unit: unit).value)
        return "\(whole) \(unitSymbol(unit)) a month"
    }

    /// Where a friend stands with a club on Invite friends: nil while they can be asked.
    static func inviteState(_ member: ClubMemberRecord?) -> String? {
        switch member?.state {
        case nil: nil
        case .joined: String(localized: "In")
        case .invited: String(localized: "Waiting")
        case .declined: member?.canInviteAgain == true ? nil : String(localized: "Not now")
        }
    }

    /// "Said not now · you can ask once more", for a friend who may be asked again.
    static func askAgain(_ member: ClubMemberRecord?) -> String? {
        member?.state == .declined && member?.canInviteAgain == true
            ? String(localized: "Said not now · you can ask once more") : nil
    }

    /// "12 of 30 people", counting the invited.
    static func seats(_ club: ClubRecord, adding: Int = 0) -> String {
        let taken = club.members.filter { $0.state != .declined }.count + adding
        return "\(taken) of \(peopleMax) people"
    }

    /// "31.2 mi run so far, so 16.8 mi to go in 11 days."
    static func toGoIn(_ club: ClubRecord, goal: Double, today: String, unit: WeightUnit = .current) -> String {
        let left = goal - club.metres
        let ran = ChallengeText.distance(club.metres, unit: unit)
        guard left > 0 else { return "\(ran) run so far: reached." }
        let days = daysLeft(month: club.month, today: today) ?? 0
        let dayWord = days == 1 ? "1 day" : "\(days) days"
        return "\(ran) run so far, so \(ChallengeText.distance(left, unit: unit)) to go in \(dayWord)."
    }

    /// "December goal", over the month card's number.
    static func goalLabel(_ club: ClubRecord) -> String {
        "\(monthName(club.month)) goal"
    }
}
