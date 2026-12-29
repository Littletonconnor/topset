import Activities
import Foundation
import Store

/// The friend's link that brought someone to Topset, kept while they make an account so it opens on Today. Kept
/// past a restart, because leaving for the code in Mail can end the app.
enum InviteLink {
    static let key = "inviteLink"

    /// Keeps a friend's link, program or workout; anything else means nothing before there is a lifter.
    ///
    /// - Returns: Whether it was one of those.
    @discardableResult
    static func keep(_ url: URL, in defaults: UserDefaults = .standard) -> Bool {
        switch DeepLink(url: url) {
        case .friend, .sharedProgram, .sharedWorkout:
            defaults.set(url.absoluteString, forKey: key)
            Diagnostics.note("invite kept for sign-up", area: "friends")
            return true
        default: return false
        }
    }

    /// Keeps the first friend's link in what someone pasted on Welcome: the link alone, or the message it came in.
    ///
    /// - Returns: Whether there was one.
    static func keep(pasted: String, in defaults: UserDefaults = .standard) -> Bool {
        pasted.split(whereSeparator: \.isWhitespace)
            .contains { word in URL(string: String(word)).map { keep($0, in: defaults) } ?? false }
    }

    /// The kept link, once.
    static func take(from defaults: UserDefaults = .standard) -> DeepLink? {
        guard let kept = defaults.string(forKey: key) else { return nil }
        defaults.removeObject(forKey: key)
        Diagnostics.note("invite opened after sign-up", area: "friends")
        return URL(string: kept).flatMap(DeepLink.init(url:))
    }
}
