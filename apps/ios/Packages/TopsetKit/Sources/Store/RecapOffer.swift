import Foundation

/// A finished month's or year's recap, offered on Today in the first week
/// after it ended, until the lifter opens it. History keeps every one.
public struct RecapOffer: Hashable, Sendable {
    public let period: RecapPeriod
    /// Days trained in it.
    public let days: Int

    /// The days of a new month a recap is offered: the 1st to the 7th.
    static let offeredDays = 7
    /// A year needs this many months with a workout, or it repeats its only month.
    static let fewestMonths = 2

    /// The recaps to offer at `now`, the year's before December's.
    /// - Parameter trainedOn: "2026-12-14" for each day trained since `readsFrom`.
    public static func offers(now: Date, trainedOn: Set<String>, calendar: Calendar = .iso) -> [RecapOffer] {
        ended(now: now, calendar: calendar).compactMap { period in
            let prefix = period.key(calendar: calendar) + "-"
            let days = trainedOn.filter { $0.hasPrefix(prefix) }
            if case .year = period, !hasYear(days) { return nil }
            return days.isEmpty ? nil : RecapOffer(period: period, days: days.count)
        }
    }

    /// Whether a year's days, "2026-12-14", fall in enough months for a recap of their own.
    public static func hasYear(_ days: some Sequence<String>) -> Bool {
        Set(days.map { $0.prefix(7) }).count >= fewestMonths
    }

    /// The first day `offers` needs; nil when nothing is offered today.
    public static func readsFrom(now: Date, calendar: Calendar = .iso) -> Date? {
        ended(now: now, calendar: calendar).map(\.start).min()
    }

    /// The periods that ended with last month, in the first week of this one.
    private static func ended(now: Date, calendar: Calendar) -> [RecapPeriod] {
        guard calendar.component(.day, from: now) <= offeredDays,
            let lastMonth = calendar.date(
                byAdding: .month, value: -1, to: RecapPeriod.month(of: now, calendar: calendar).start)
        else { return [] }
        let month = RecapPeriod.month(of: lastMonth, calendar: calendar)
        guard calendar.component(.month, from: now) == 1 else { return [month] }
        return [.year(of: lastMonth, calendar: calendar), month]
    }

    /// Where the recaps opened so far are kept: "2026-11,2026".
    public static let openedKey = "recap.opened"

    /// Whether `opened`, the text kept under `openedKey`, holds this recap.
    public func isOpened(in opened: String) -> Bool {
        Self.isOpened(period.key(), in: opened)
    }

    /// The recap was read: its row leaves Today.
    public static func markOpened(_ period: RecapPeriod, defaults: UserDefaults = .standard) {
        markOpened(period.key(), defaults: defaults)
    }

    /// Whether the recap named `key` was opened, by the text kept under `openedKey`.
    public static func isOpened(_ key: String, in opened: String) -> Bool {
        opened.split(separator: ",").contains { $0 == key }
    }

    /// The same for a recap with a name of its own, such as the first month's.
    public static func markOpened(_ key: String, defaults: UserDefaults = .standard) {
        let opened = (defaults.string(forKey: openedKey) ?? "").split(separator: ",").map(String.init)
        guard !opened.contains(key) else { return }
        defaults.set((opened + [key]).joined(separator: ","), forKey: openedKey)
    }
}
