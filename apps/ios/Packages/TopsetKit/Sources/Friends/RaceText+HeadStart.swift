import Contracts
import Foundation

/// What a head start on walks and runs says: who begins ahead, by how much, and why.
extension RaceText {
    /// A usual week for someone with no recent walks or runs, as the server counts it.
    private static let newWeek = 5000.0

    /// Metres each person would start ahead, by athlete id: the gap between
    /// their usual week and the biggest, over the days it runs. The server works out the ones that count.
    static func headStarts(_ people: [FriendRecord], days: Int) -> [String: Double] {
        let most = people.map { $0.usualWeekM ?? newWeek }.max() ?? 0
        return people.reduce(into: [:]) { starts, person in
            starts[person.athleteID] = (most - (person.usualWeekM ?? newWeek)) * Double(days) / 7
        }
    }

    /// Under the switch: "Maya starts 4 mi ahead. You cover 10 mi in a usual week, and Maya covers 6 mi."
    /// With several friends, how it is worked out.
    static func headStart(_ people: [FriendRecord], days: Int) -> String {
        guard let me = people.first(where: \.me), people.count == 2, let friend = people.first(where: { !$0.me }),
            let myWeek = me.usualWeekM, let theirWeek = friend.usualWeekM
        else { return String(localized: "Whoever covers less in a usual week starts further along.") }
        let name = FriendsText.firstName(friend.displayName)
        let starts = headStarts(people, days: days)
        let (mine, theirs) = (starts[me.athleteID] ?? 0, starts[friend.athleteID] ?? 0)
        guard isShown(max(mine, theirs)) else {
            return String(localized: "You and \(name) cover about the same in a week, so you’d start together.")
        }
        let who =
            mine > 0
            ? String(localized: "You start \(FriendsText.distance(mine)) ahead.")
            : String(localized: "\(name) starts \(FriendsText.distance(theirs)) ahead.")
        let usual = String(
            localized:
                "You cover \(FriendsText.distance(myWeek)) in a usual week, and \(name) covers \(FriendsText.distance(theirWeek))."
        )
        return "\(who) \(usual)"
    }

    /// Beside someone's distance: "4 mi head start"; nil without one.
    static func headStart(_ side: Race.Side) -> String? {
        isShown(side.headStart) ? String(localized: "\(FriendsText.distance(side.headStart)) head start") : nil
    }

    /// On the path where someone began: "Maya started here".
    static func startedHere(_ side: Race.Side) -> String {
        side.me ? String(localized: "You started here") : String(localized: "\(side.firstName) started here")
    }

    /// Under a tenth of a mile or a kilometre reads as nothing.
    private static func isShown(_ metres: Double) -> Bool { FriendsText.gap(metres, past: 0) > 0 }
}
