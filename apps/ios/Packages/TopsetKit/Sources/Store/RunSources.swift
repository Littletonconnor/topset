import Foundation

/// The apps whose runs, walks and hikes Topset leaves in Apple Health:
/// You › Apple Health › Runs from your apps. Kept on the phone.
public enum RunSources {
    static let key = "health.runs.skipped"

    /// The apps the lifter turned off, by the name Health gives them.
    public static func skipped(_ defaults: UserDefaults = .standard) -> Set<String> {
        Set(defaults.stringArray(forKey: key) ?? [])
    }

    /// Turns one app's runs on or off for imports from now on.
    public static func set(_ source: String, on: Bool, _ defaults: UserDefaults = .standard) {
        var skipped = skipped(defaults)
        if on { skipped.remove(source) } else { skipped.insert(source) }
        defaults.set(skipped.sorted(), forKey: key)
    }
}
