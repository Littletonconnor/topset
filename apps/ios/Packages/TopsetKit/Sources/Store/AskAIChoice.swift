import Foundation

/// Which connected AI Ask your AI asks: one entry per app, most recently used
/// first, and the one picked. The pick is the lifter's last choice while it is
/// still connected, else the app that used Topset most recently.
public struct AskAIChoice: Equatable {
    public struct Entry: Equatable, Identifiable {
        public let client: AIClient
        public let lastUsedAt: Date?
        public let connectedAt: Date
        /// "Last used today", worked out once with the choice.
        public var detail = ""

        public var id: AIClient { client }
    }

    public let entries: [Entry]
    public let selected: AIClient?
    /// "ChatGPT", "Claude or ChatGPT", or nil before any is connected.
    public let names: String?
    /// "ChatGPT", "Claude and ChatGPT", or nil before any is connected.
    public let allNames: String?

    public init(connections: [AIConnection], remembered: String?, now: Date = .now) {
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
            var entry = Entry(
                client: connection.client, lastUsedAt: connection.lastUsedAt, connectedAt: connection.connectedAt)
            entry.detail = Self.detail(entry, now: now)
            return entry
        }
        let pick = remembered.flatMap(AIClient.init(rawValue:))
        selected = entries.contains { $0.client == pick } ? pick : entries.first?.client
        let clientNames = entries.map(\.client.name)
        names = clientNames.isEmpty ? nil : clientNames.formatted(.list(type: .or))
        allNames = clientNames.isEmpty ? nil : clientNames.formatted(.list(type: .and))
    }

    /// Programs' Ask your AI row: "ChatGPT builds it", "Claude or ChatGPT
    /// builds it", or "Connect an AI first".
    public var buildsDetail: String {
        guard let names else { return String(localized: "Connect an AI first") }
        return String(localized: "\(names) builds it")
    }

    /// "Last used today", "Last used 3 Dec", or "Connected 10 Dec".
    public static func detail(_ entry: Entry, now: Date = .now, calendar: Calendar = .current) -> String {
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
