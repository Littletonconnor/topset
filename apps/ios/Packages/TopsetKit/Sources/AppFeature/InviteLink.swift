import Activities
import Foundation
import Store

/// The friend's link that brought someone to Topset, kept while they make an account so it opens on Today. Kept
/// past a restart, because leaving for the code in Mail can end the app.
enum InviteLink {
    static let key = "inviteLink"

    /// Keeps a friend's link or a friend's program; anything else means nothing before there is a lifter.
    static func keep(_ url: URL, in defaults: UserDefaults = .standard) {
        switch DeepLink(url: url) {
        case .friend, .sharedProgram:
            defaults.set(url.absoluteString, forKey: key)
            Diagnostics.note("invite kept for sign-up", area: "friends")
        default: break
        }
    }

    /// The kept link, once.
    static func take(from defaults: UserDefaults = .standard) -> DeepLink? {
        guard let kept = defaults.string(forKey: key) else { return nil }
        defaults.removeObject(forKey: key)
        Diagnostics.note("invite opened after sign-up", area: "friends")
        return URL(string: kept).flatMap(DeepLink.init(url:))
    }
}
