import Foundation
import SwiftData

/// Opens a debug build straight onto one screen, so CI can screenshot every
/// screen without tapping through the app: `scripts/xcode.sh screenshots`
/// launches with `-TopsetSeed week3 -TopsetScreen settings-training`, and
/// each screen that owns a navigation stack or a sheet reads `current` once,
/// as it first appears. Release builds never have a screen to open.
public enum ScreenTour {
    /// The launch argument's key, as `UserDefaults` reads it.
    public static let key = "TopsetScreen"

    /// The screen this launch opens, such as "settings-training"; nil when
    /// the app opens as usual.
    public static var current: String? {
        #if DEBUG
            UserDefaults.standard.string(forKey: key)
        #else
            nil
        #endif
    }

    /// The part after `prefix-` when the tour opens a screen in that group:
    /// "training" for `settings-training` and the prefix "settings".
    public static func page(in prefix: String) -> String? {
        guard let current, current.hasPrefix(prefix + "-") else { return nil }
        return String(current.dropFirst(prefix.count + 1))
    }

    /// Makes the seeded lifter match the screen: appearance follows the
    /// simulator so light and dark screenshots differ, and a `setup-<step>`
    /// screen reopens setup on that step while every other screen has setup done.
    @MainActor
    public static func prepare(_ context: ModelContext) {
        guard current != nil, let athlete = Profile(context: context).current() else { return }
        Profile(context: context).preferences(of: athlete).appearance = .system
        athlete.setupStep = page(in: "setup").flatMap(SetupStep.init(rawValue:))
        try? context.save()
    }
}
