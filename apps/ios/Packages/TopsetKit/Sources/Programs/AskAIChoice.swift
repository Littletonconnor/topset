import Foundation
import Store

/// Which connected AI Ask your AI asks: one entry per app, most recently used
/// first, and the one picked. The pick is the lifter's last choice while it is
/// still connected, else the app that used Topset most recently.
struct AskAIChoice: Equatable {
    struct Entry: Equatable, Identifiable {
        let client: AIClient
        let lastUsedAt: Date?
        let connectedAt: Date

        var id: AIClient { client }
    }

    let entries: [Entry]
    let selected: AIClient?

    init(connections: [AIConnection], remembered: String?) {
        let sorted = connections.filter(\.isActive).sorted { lhs, rhs in
            switch (lhs.lastUsedAt, rhs.lastUsedAt) {
            case (let left?, let right?): left > right
            case (.some, nil): true
            case (nil, .some): false
            case (nil, nil): lhs.connectedAt < rhs.connectedAt
            }
        }
        var seen = Set<AIClient>()
        entries = sorted.compactMap { connection in
            guard seen.insert(connection.client).inserted else { return nil }
            return Entry(
                client: connection.client, lastUsedAt: connection.lastUsedAt, connectedAt: connection.connectedAt)
        }
        let pick = remembered.flatMap(AIClient.init(rawValue:))
        selected = entries.contains { $0.client == pick } ? pick : entries.first?.client
    }

    /// "ChatGPT", "Claude or ChatGPT", or nil before any is connected.
    var names: String? {
        entries.isEmpty ? nil : entries.map(\.client.name).formatted(.list(type: .or))
    }

    /// "Last used today", "Last used 3 Dec", or "Connected 10 Dec".
    static func detail(_ entry: Entry, now: Date = .now, calendar: Calendar = .current) -> String {
        guard let used = entry.lastUsedAt else {
            return String(localized: "Connected \(day(entry.connectedAt, now: now, calendar: calendar))")
        }
        return String(localized: "Last used \(day(used, now: now, calendar: calendar))")
    }

    private static func day(_ date: Date, now: Date, calendar: Calendar) -> String {
        if calendar.isDate(date, inSameDayAs: now) { return String(localized: "today") }
        if let yesterday = calendar.date(byAdding: .day, value: -1, to: now),
            calendar.isDate(date, inSameDayAs: yesterday)
        {
            return String(localized: "yesterday")
        }
        return date.formatted(.dateTime.day().month(.abbreviated))
    }
}
