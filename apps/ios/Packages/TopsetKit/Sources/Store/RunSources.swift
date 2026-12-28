import Foundation

/// The wearables and apps whose cardio Topset leaves in Apple Health: the
/// switches in You › Health and wearables. Kept with their account, by `title`.
public enum RunSources {
    static let key = "health.runs.skipped"

    /// The name the lifter knows it by, from the one Health gives it: Fitbit's
    /// app is called Google Health, Garmin's Connect, and a watch has its owner's name.
    public static func title(_ source: String) -> String {
        if source.localizedCaseInsensitiveContains("Apple Watch") { return "Apple Watch" }
        return switch source.lowercased() {
        case "google health": "Fitbit"
        case "connect", "garmin connect": "Garmin"
        case "whoop": "Whoop"
        default: source
        }
    }

    /// The ones the lifter turned off.
    public static func skipped(_ defaults: UserDefaults = .standard) -> Set<String> {
        Set((defaults.stringArray(forKey: key) ?? []).map(title))
    }

    /// Turns one's cardio on or off for imports from now on.
    public static func set(_ source: String, on: Bool, _ defaults: UserDefaults = .standard) {
        var skipped = skipped(defaults)
        if on { skipped.remove(source) } else { skipped.insert(source) }
        defaults.set(skipped.sorted(), forKey: key)
    }
}
