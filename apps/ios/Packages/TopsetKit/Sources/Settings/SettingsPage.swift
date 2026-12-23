import Foundation

/// The screens pushed from You.
enum SettingsPage: Hashable {
    case profile
    /// Weight, measurements and progress photos.
    case body
    /// One measure's entries, by `MetricKind` raw value.
    case measurement(String)
    case photos
    case units
    case training
    case connections
    /// One AI connection, by id, so Apple Health's rows can open it too.
    case connection(String)
    case health
    /// Strava, Garmin and other apps whose runs come in through Health.
    case runSources
    case notifications
    case sounds
    case appearance
    case data
    /// What is waiting to reach the server, and Sync now.
    case sync
    /// How to use Topset: the practice pages again, and every topic.
    case guide
    /// One of the guide's topics, by id.
    case topic(String)
    case account
    case feedback
    case about

    /// The page a `-TopsetScreen settings-<name>` launch opens.
    init?(tour name: String) {
        let pages: [String: SettingsPage] = [
            "profile": .profile, "body": .body, "photos": .photos, "units": .units, "training": .training,
            "connections": .connections,
            "health": .health, "run-sources": .runSources, "notifications": .notifications, "sounds": .sounds,
            "appearance": .appearance,
            "data": .data,
            "guide": .guide, "guide-topic": .topic("missed-day"),
            "sync": .sync, "account": .account, "feedback": .feedback, "about": .about,
        ]
        if let page = pages[name] {
            self = page
        } else if name.hasPrefix("guide-topic-") {
            self = .topic(String(name.dropFirst("guide-topic-".count)))
        } else {
            return nil
        }
    }
}
