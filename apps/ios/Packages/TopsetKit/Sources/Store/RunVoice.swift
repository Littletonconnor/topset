import Foundation

/// Whether a tracked run or walk says each mile's (or km's) time out loud:
/// You › Sounds and haptics. On until turned off, and kept with their account.
public enum RunVoice {
    public static let key = "run.speaks"

    public static func isOn(_ defaults: UserDefaults = .standard) -> Bool {
        defaults.object(forKey: key) as? Bool ?? true
    }
}
