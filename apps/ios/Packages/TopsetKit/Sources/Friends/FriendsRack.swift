import Contracts
import DesignSystem
import Foundation
import Store
import Training

/// Who trained on which of the last seven days: a shelf for each person, a kettlebell under every day they did.
struct FriendsRack: Equatable {
    let rack: DayRack

    /// More than this and the rack fills the screen.
    static let most = 5
    private static let days = 7

    var isEmpty: Bool { rack.shelves.isEmpty }

    /// The lifter first, then whoever trained most. Someone who hides their workouts has no shelf.
    init(_ tab: FriendsTabRecord, week: FriendsWeek, sharesDays: Bool, now: Date = .now, calendar: Calendar = .current)
    {
        let today = LocalDate.string(for: now, calendar: calendar)
        let columns = (0..<Self.days).map { LocalDay.adding($0 + 1 - Self.days, to: today) }
        func shelf(_ news: FriendNews, name: String, own: [String]) -> DayRack.Shelf {
            let person = news.friend
            // A friend further east can already be on tomorrow, which stands under today.
            let trained = Set((person.days + own).compactMap { columns.firstIndex(of: min($0, today)) })
            return .init(
                id: person.athleteID,
                front: .person(
                    name: name,
                    owner: .init(id: person.athleteID, isMe: person.me, fullName: person.displayName)),
                trained: trained, color: week.colors[person.athleteID] ?? .black,
                spoken: [
                    String(localized: "Trained \(trained.count) of the last 7 days"),
                    FriendsText.newest(news, now: now, calendar: calendar),
                ].compactMap(\.self).joined(separator: ". "))
        }
        let me = sharesDays ? tab.people.first(where: \.me) : nil
        let mine = me.map {
            shelf(FriendNews(friend: $0, workout: tab.mine?.first), name: String(localized: "You"), own: week.own.days)
        }
        let theirs = week.friends.filter { $0.friend.week != nil }.map { shelf($0, name: $0.name, own: []) }
            .enumerated().sorted { ($1.element.trained.count, $0.offset) < ($0.element.trained.count, $1.offset) }
            .map(\.element)
        rack = DayRack(
            days: columns.map { day in
                if day == today { return String(localized: "Today") }
                return LocalDate.date(from: day, calendar: calendar)?.formatted(.dateTime.weekday(.abbreviated)) ?? ""
            },
            shelves: Array(([mine].compactMap(\.self) + theirs).prefix(Self.most)), now: .column(Self.days - 1))
    }

    /// The friends with no shelf: they hide their workouts, or the rack is full.
    func without(_ friends: [FriendNews]) -> [FriendNews] {
        let on = Set(rack.shelves.map(\.id))
        return friends.filter { !on.contains($0.id) }
    }

    /// What goes under the rack: friends in rows, and whether the way to all of them follows.
    /// - Parameter isLargest: the largest text, where rows say what the rack can't, for as many as it holds.
    static func under(_ rack: FriendsRack?, _ friends: [FriendNews], isLargest: Bool) -> (
        rows: [FriendNews], hasMore: Bool
    ) {
        if isLargest { return (Array(friends.prefix(most)), friends.count > most) }
        let others = rack?.without(friends) ?? []
        let isFull = others.count > most || others.contains { $0.friend.week != nil }
        return isFull ? ([], true) : (others, false)
    }
}
