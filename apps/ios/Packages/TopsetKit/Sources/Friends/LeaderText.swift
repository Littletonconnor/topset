import Contracts
import DesignSystem
import Foundation

/// Every line the leaderboard says, kept apart from its views so each wording is tested.
enum LeaderText {
    // MARK: What each view counts, and since when

    static let trophiesMeasure = String(localized: "Challenges won, all time")
    static let recordsMeasure = String(localized: "The best of each, last 3 months")
    static let weeksMeasure = String(localized: "Weeks you finished your plan, of the last 13")
    static let bestsMeasure = String(localized: "Times a lift’s est. max went up, last 3 months")

    // MARK: Trophies

    /// "2 trophies to catch Maya", "1 trophy ahead of Maya".
    static func trophies(_ gap: LeaderGap) -> String {
        switch gap {
        case .open: String(localized: "Win the first trophy")
        case .level(let other): level(other)
        case .others(let lead): String(localized: "\(lead.person.name) has the most trophies")
        case .ahead(let count, let next): String(localized: "\(trophies(count)) ahead of \(next.name)")
        case .behind(let count, let above): String(localized: "\(trophies(count)) to catch \(above.name)")
        }
    }

    /// "1 trophy", "7 trophies".
    static func trophies(_ count: Int) -> String {
        count == 1 ? String(localized: "1 trophy") : String(localized: "\(count) trophies")
    }

    /// "1 challenge won", "9 challenges won".
    static func won(_ count: Int) -> String {
        count == 1 ? String(localized: "1 challenge won") : String(localized: "\(count) challenges won")
    }

    static func shelf(_ person: Leaders.Person) -> String {
        person.me ? String(localized: "Your trophies") : String(localized: "\(person.name)’s trophies")
    }

    /// "Your first trophy", "Your 7th trophy".
    static func newest(_ count: Int) -> String {
        count <= 1
            ? String(localized: "Your first trophy")
            : String(localized: "Your \(ordinals.string(from: count as NSNumber) ?? "\(count)") trophy")
    }

    /// "7th", "21st".
    private static let ordinals: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.numberStyle = .ordinal
        return formatter
    }()

    // MARK: Weeks and new bests

    static func weeks(_ gap: LeaderGap) -> String {
        switch gap {
        case .open: String(localized: "Finish this week to go first")
        case .ahead(let count, let next): String(localized: "\(fullWeeks(count)) than \(next.name)")
        case .level(let other): level(other)
        case .behind(let count, let above): String(localized: "\(fullWeeks(count)) to catch \(above.name)")
        case .others(let lead): String(localized: "\(lead.person.name) leads with \(weeks(lead.count))")
        }
    }

    /// "1 more full week", which reads as weeks done, never as time gone by.
    private static func fullWeeks(_ count: Int) -> String {
        count == 1 ? String(localized: "1 more full week") : String(localized: "\(count) more full weeks")
    }

    /// "1 week", "12 weeks".
    static func weeks(_ count: Int) -> String {
        count == 1 ? String(localized: "1 week") : String(localized: "\(count) weeks")
    }

    static func bests(_ gap: LeaderGap) -> String {
        switch gap {
        case .open: String(localized: "Set the first new best")
        case .ahead(let count, let next): String(localized: "\(bests(count)) ahead of \(next.name)")
        case .level(let other): level(other)
        case .behind(let count, let above): String(localized: "\(bests(count)) to catch \(above.name)")
        case .others(let lead): String(localized: "\(lead.person.name) leads with \(bests(lead.count))")
        }
    }

    /// "1 new best", "12 new bests".
    static func bests(_ count: Int) -> String {
        count == 1 ? String(localized: "1 new best") : String(localized: "\(count) new bests")
    }

    private static func level(_ other: Leaders.Person) -> String {
        String(localized: "You and \(other.name) are tied")
    }

    /// "Riley keeps days private", under a ranking they aren't in; nil when everyone is.
    static func hidden(_ people: [Leaders.Person], _ what: String) -> String? {
        FriendsText.everyone(people.map(\.name)).map {
            people.count == 1
                ? String(localized: "\($0) keeps \(what) private") : String(localized: "\($0) keep \(what) private")
        }
    }

    /// Under a new best: "Maya, today".
    static func who(_ best: Leaders.Best, now: Date = .now) -> String {
        "\(best.person.name), \(FriendsText.when(best.record.localDate, now: now))"
    }
}
