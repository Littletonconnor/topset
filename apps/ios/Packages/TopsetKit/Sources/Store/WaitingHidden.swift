import Foundation

/// The cards on Waiting on you that the lifter took away with ✕, by id, and when. Kept with their account, so a card
/// stays away on their next phone too.
public struct WaitingHidden: Equatable, Sendable {
    public static let key = "today.waiting.hidden"
    /// By then whatever the card was about is long over.
    private static let lasts: TimeInterval = 365 * 86_400

    private var hiddenAt: [String: Date]

    /// - Parameter data: what `key` holds.
    public init(_ data: Data?) {
        hiddenAt =
            data.flatMap { data in
                Diagnostics.attempt { try JSONDecoder().decode([String: Date].self, from: data) }
            } ?? [:]
    }

    /// What `key` is to hold.
    public var stored: Data? { Diagnostics.attempt { try JSONEncoder().encode(hiddenAt) } }

    public var ids: Set<String> { Set(hiddenAt.keys) }

    /// - Parameter days: how long ✕ hides this card; nil for good.
    public func has(_ id: String, for days: Int?, at date: Date = .now) -> Bool {
        guard let at = hiddenAt[id] else { return false }
        return days.map { date < at.addingTimeInterval(Double($0) * 86_400) } ?? true
    }

    public func adding(_ id: String, at date: Date = .now) -> WaitingHidden {
        var next = self
        next.hiddenAt = hiddenAt.filter { date.timeIntervalSince($0.value) < Self.lasts }
        next.hiddenAt[id] = date
        return next
    }

    /// For Undo.
    public func removing(_ id: String) -> WaitingHidden {
        var next = self
        next.hiddenAt[id] = nil
        return next
    }
}
