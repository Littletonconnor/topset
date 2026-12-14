/// The finding the lifter just cleared, held off Home while its Undo shows.
/// Only one waits at a time: clearing another hands back the first to dismiss
/// for good, so nothing the lifter cleared ever comes back.
struct PendingClear: Equatable {
    private(set) var id: String?

    /// Holds `id`; returns the finding cleared before it, now to be dismissed.
    mutating func clear(_ id: String) -> String? {
        let earlier = self.id
        self.id = id
        return earlier == id ? nil : earlier
    }

    /// Undo: the finding goes back on Home and nothing is dismissed.
    mutating func undo() {
        id = nil
    }

    /// The toast went, Home left the screen or the app left the foreground:
    /// returns the finding to dismiss now.
    mutating func take() -> String? {
        defer { id = nil }
        return id
    }
}
