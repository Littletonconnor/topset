import Contracts
import DesignSystem
import Foundation

/// Every line the leaderboard says, kept apart from its views so each wording is tested.
enum LeaderText {
    // MARK: What each view ranks

    static let trophiesTitle = String(localized: "Most challenges won")
    static let recordsTitle = String(localized: "Best lifts and runs")
    static let weeksTitle = String(localized: "Most weeks on plan")
    static let bestsTitle = String(localized: "Most new bests")

    // MARK: Since when, and how the lifter stands

    /// "All time · 2 more to catch Maya"; before anyone has won, only how to go first.
    static func trophiesLine(_ gap: LeaderGap?) -> String {
        line(String(localized: "All time"), gap, first: String(localized: "Win one to take the lead"))
    }

    /// "Last 3 months · You hold the squat record".
    static func recordsLine(_ boards: [RecordBoard]) -> String {
        let standing = RecordText.headline(boards)
        return boards.isEmpty ? standing : since(String(localized: "Last 3 months"), standing)
    }

    /// "Last 13 weeks · 1 more to catch Maya".
    static func weeksLine(_ gap: LeaderGap?) -> String {
        gap == nil
            ? String(localized: "Days are private")
            : line(String(localized: "Last 13 weeks"), gap, first: String(localized: "Finish this week to go first"))
    }

    /// "Last 3 months · 2 more to catch Alex".
    static func bestsLine(_ gap: LeaderGap?) -> String {
        gap == nil
            ? String(localized: "Strength is private")
            : line(String(localized: "Last 3 months"), gap, first: String(localized: "Set the first new best"))
    }

    private static func line(_ period: String, _ gap: LeaderGap?, first: String) -> String {
        switch gap {
        case nil: period
        case .open: first
        case .ahead(let count, let next): since(period, String(localized: "\(count) ahead of \(next.name)"))
        case .level(let other): since(period, level(other))
        case .behind(let count, let above): since(period, String(localized: "\(count) more to catch \(above.name)"))
        case .others(let lead): since(period, String(localized: "\(lead.person.name) leads with \(lead.count)"))
        }
    }

    private static func since(_ period: String, _ standing: String) -> String { "\(period) · \(standing)" }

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

    /// "1 week", "12 weeks".
    static func weeks(_ count: Int) -> String {
        count == 1 ? String(localized: "1 week") : String(localized: "\(count) weeks")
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
