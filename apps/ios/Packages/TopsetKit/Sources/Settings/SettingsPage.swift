import Foundation

/// The screens pushed from You.
enum SettingsPage: Hashable {
    case profile
    /// How many lifters there are, and everyone by name.
    case people
    /// Weight and measurements.
    case body
    /// One measure's entries, by `MetricKind` raw value.
    case measurement(String)
    /// The exercises, equipment and weights the lifter trains with.
    case gym
    case training
    case connections
    /// One AI connection, by id, so its row can open it.
    case connection(String)
    /// Apple Health, and what the lifter wears, connected through it.
    case health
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
    /// The free week, the subscription, or free access.
    case plan
    case feedback
    case about

    /// The page a `-TopsetScreen settings-<name>` launch opens.
    init?(tour name: String) {
        let pages: [String: SettingsPage] = [
            "profile": .profile, "people": .people, "body": .body, "gym": .gym, "training": .training,
            "connections": .connections,
            "health": .health, "notifications": .notifications, "sounds": .sounds,
            "appearance": .appearance,
            "data": .data,
            "guide": .guide, "guide-topic": .topic("missed-day"),
            "sync": .sync, "account": .account, "plan": .plan, "plan-paying": .plan, "plan-failed": .plan,
            "plan-gift": .plan, "feedback": .feedback, "about": .about,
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
