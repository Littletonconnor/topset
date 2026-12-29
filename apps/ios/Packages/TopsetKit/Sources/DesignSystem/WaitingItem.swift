import SwiftUI

/// One thing waiting for the lifter's answer on Today: how last week went, an AI's
/// draft, a race to answer. Each feature makes its own, and Home lists them
/// together, so every one reads and works the same way on its `WaitingCard`.
public struct WaitingItem: Identifiable {
    /// This one question's own: ✕ hides it for good, so the next week's or the next friend's has another.
    public let id: String
    /// Days until a card hidden with ✕ asks again, while it still waits; nil for never.
    public let hiddenDays: Int?
    public let title: String
    public let detail: String
    /// What a tap does or opens: "Join", "Review", "See challenge".
    public let button: String
    let picture: WaitingPicture
    /// The AI app it is from, whose mark stands before the detail.
    let client: String?
    /// A question's no, beside its yes.
    let decline: Decline?
    let open: () -> Void
    /// What a tap on the card opens, when there is more to choose than the buttons.
    let more: (() -> Void)?
    /// Called once the whole card has been on screen.
    let onSeen: (() -> Void)?

    /// A no that is worth a tap of its own: "No", and what it does.
    public struct Decline {
        let title: String
        let action: () -> Void

        public init(_ title: String, action: @escaping () -> Void) {
            self.title = title
            self.action = action
        }
    }

    /// - Parameters:
    ///   - picture: what or who it is about.
    ///   - client: the stored name of the AI app it is from.
    ///   - hiddenDays: how long ✕ hides something that goes on needing the lifter.
    public init(
        id: String, title: String, detail: String, button: String, picture: WaitingPicture, client: String? = nil,
        hiddenDays: Int? = nil, decline: Decline? = nil, more: (() -> Void)? = nil, onSeen: (() -> Void)? = nil,
        open: @escaping () -> Void
    ) {
        self.id = id
        self.hiddenDays = hiddenDays
        self.title = title
        self.detail = detail
        self.button = button
        self.picture = picture
        self.client = client
        self.decline = decline
        self.more = more
        self.onSeen = onSeen
        self.open = open
    }
}
