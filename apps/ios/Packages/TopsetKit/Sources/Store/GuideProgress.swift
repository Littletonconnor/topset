import Foundation

/// How far the first-day guide has got on this phone. It begins as setup
/// ends and never again: a lifter who signs back in, or who had Topset before
/// the guide, never has it opened for them. Closed halfway, it reopens on the
/// same page.
public struct GuideProgress {
    /// The page the guide is on, by name; empty while no guide runs.
    public static let pageKey = "guide.page"
    static let seenKey = "guide.seen"
    static let nextKey = "guide.next"

    private let defaults: UserDefaults

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    /// The page to reopen on; nil while no guide runs.
    public var page: String? {
        defaults.string(forKey: Self.pageKey).flatMap { $0.isEmpty ? nil : $0 }
    }

    /// Where setup asked to go once the guide is over, kept while it runs.
    public var next: String? { defaults.string(forKey: Self.nextKey) }

    /// Starts the guide on `page` as setup ends. False when this phone has
    /// already had it, so the caller goes straight on.
    public func begin(on page: String, then next: String) -> Bool {
        guard !defaults.bool(forKey: Self.seenKey) else { return false }
        defaults.set(true, forKey: Self.seenKey)
        defaults.set(next, forKey: Self.nextKey)
        defaults.set(page, forKey: Self.pageKey)
        return true
    }

    public func turn(to page: String) {
        defaults.set(page, forKey: Self.pageKey)
    }

    /// Finished or skipped. It stays seen, so it doesn't open again.
    public func end() {
        defaults.removeObject(forKey: Self.pageKey)
        defaults.removeObject(forKey: Self.nextKey)
    }

    /// Setup is about to run again for someone who has already used Topset.
    public func markSeen() {
        defaults.set(true, forKey: Self.seenKey)
    }

    /// The account left this phone: whoever signs up next gets the guide.
    public func forget() {
        end()
        defaults.removeObject(forKey: Self.seenKey)
    }
}
