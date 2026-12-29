import Contracts
import DesignSystem
import Foundation
import Store
import Training

/// What goes on a rack of kettlebells: one for each workout, gold for one with a new best.
struct WorkoutRack: Equatable {
    let shelves: [KettlebellShelf]
    /// How many workouts are on it.
    var total: Int { counts.reduce(0, +) }
    private let counts: [Int]

    /// More than this and the rack fills the screen.
    static let most = 5
    /// How far back a rack of people goes, today included.
    static let days = 28

    /// Someone's last three months, a shelf each, this one last.
    ///
    /// - Parameters:
    ///   - days: "2026-12-18", the days they lifted, in any order.
    ///   - bests: the ones with a new best.
    init(days: [String], bests: [String], color: PlateColor, now: Date = .now, calendar: Calendar = .current) {
        let byMonth = Dictionary(grouping: Set(days).sorted()) { $0.prefix(7) }
        let gold = Set(bests)
        let rows = (0..<3).reversed().compactMap { ago -> (String, String, [String])? in
            guard let month = calendar.date(byAdding: .month, value: -ago, to: now) else { return nil }
            let key = LocalDate.string(for: month, calendar: calendar).prefix(7)
            return (String(key), month.formatted(.dateTime.month(.wide)), byMonth[key] ?? [])
        }
        shelves = rows.map { key, name, days in
            KettlebellShelf(id: key, name: name, bells: days.map(gold.contains), color: color)
        }
        counts = rows.map(\.2.count)
    }

    /// The lifter's last four weeks and their friends', the lifter first, then whoever trained most. Someone who
    /// hides their workouts has no shelf.
    init(_ tab: FriendsTabRecord, week: FriendsWeek, sharesDays: Bool, now: Date = .now) {
        let since = Calendar.current.date(byAdding: .day, value: 1 - Self.days, to: now) ?? now
        let from = LocalDate.string(for: since)
        func row(_ news: FriendNews, name: String, own: [String]) -> (shelf: KettlebellShelf, count: Int) {
            let person = news.friend
            let days = Set(person.days + own).filter { $0 >= from }.sorted()
            let shelf = KettlebellShelf(
                id: person.athleteID, name: name, bells: days.map(Set(person.bestDays ?? []).contains),
                detail: Self.newest(news, now: now), color: week.colors[person.athleteID] ?? .black,
                owner: .init(id: person.athleteID, isMe: person.me))
            return (shelf, days.count)
        }
        let me = sharesDays ? tab.people.first(where: \.me) : nil
        let mine = me.map {
            row(FriendNews(friend: $0, workout: tab.mine?.first), name: String(localized: "You"), own: week.own.days)
        }
        let theirs = week.friends.filter { $0.friend.week != nil }.map { row($0, name: $0.name, own: []) }.enumerated()
            .sorted { ($1.element.count, $0.offset) < ($0.element.count, $1.offset) }.map(\.element)
        let rows = ([mine].compactMap(\.self) + theirs).prefix(Self.most)
        shelves = rows.map(\.shelf)
        counts = rows.map(\.count)
    }

    /// "Upper, today"; empty for someone with no workout in three months, so their count stays beside their name.
    private static func newest(_ news: FriendNews, now: Date) -> String { FriendsText.newest(news, now: now) ?? "" }

    /// The friends with no shelf: they hide their workouts, or the rack is full.
    func without(_ friends: [FriendNews]) -> [FriendNews] {
        let on = Set(shelves.map(\.id))
        return friends.filter { !on.contains($0.id) }
    }
}
