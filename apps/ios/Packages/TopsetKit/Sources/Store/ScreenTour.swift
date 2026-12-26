import Contracts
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

    /// The launch argument that pins light or dark, such as
    /// `-TopsetAppearance dark`: UI tests can't switch the simulator's own
    /// appearance from xcodebuild, so the app applies it itself.
    public static let appearanceKey = "TopsetAppearance"

    /// The launch argument that starts from an empty phone, such as
    /// `-TopsetFresh YES`, because UI tests can't delete the app between launches.
    public static let freshKey = "TopsetFresh"

    /// Light or dark when the launch pins one; nil follows the lifter's setting.
    public static var appearance: Preferences.Appearance? {
        #if DEBUG
            UserDefaults.standard.string(forKey: appearanceKey).flatMap(Preferences.Appearance.init(rawValue:))
        #else
            nil
        #endif
    }

    /// Deletes the database files before the store opens, when the launch
    /// asks for an empty phone. Release builds never delete anything.
    public static func eraseIfAsked() {
        #if DEBUG
            guard UserDefaults.standard.bool(forKey: freshKey) else { return }
            let folder = URL.applicationSupportDirectory
            for suffix in ["", "-shm", "-wal"] {
                try? FileManager.default.removeItem(at: folder.appending(path: "default.store" + suffix))
            }
            try? FileManager.default.removeItem(at: folder.appending(path: "run-in-progress.txt"))
            RunRouteFiles().removeAll()
            StarterRow.forget()
            WeightGoal.end(.standard)
            MaxDayRun.forget(.standard)
        #endif
    }

    /// The part after `prefix-` when the tour opens a screen in that group:
    /// "training" for `settings-training` and the prefix "settings".
    public static func page(in prefix: String) -> String? {
        guard let current, current.hasPrefix(prefix + "-") else { return nil }
        return String(current.dropFirst(prefix.count + 1))
    }

    /// What a friend link finds when the tour opens one, with no server to
    /// ask: `friend-invite` a person to add, `friend-invite-friends` one who is
    /// a friend already, `friend-invite-dead` a replaced link. Nil otherwise.
    static var invite: SyncService.InviteLookup? {
        func riley(already: Bool) -> SyncService.InviteLookup {
            .found(.init(athleteID: "ath_riley", displayName: "Riley Chen", alreadyFriends: already))
        }
        return switch current {
        case "friend-invite": riley(already: false)
        case "friend-invite-friends": riley(already: true)
        case "friend-invite-dead": .dead
        default: nil
        }
    }

    /// What a program link finds when the tour opens one: `shared-program` a friend's to start,
    /// `shared-program-dead` one no longer shared. Nil otherwise.
    static var sharedProgram: SyncService.SharedProgramLookup? {
        switch current {
        case "shared-program": DemoFriends(now: .now).sharedProgram.map(SyncService.SharedProgramLookup.found)
        case "shared-program-dead": .dead
        default: nil
        }
    }

    /// The AI a `guide-draft` launch names, as the seeded lifters have none connected.
    public static var guideAI: String? { page(in: "guide") == "draft" ? "Claude" : nil }

    /// Makes the seeded lifter match the screen: appearance follows the
    /// launch's pinned appearance, or the simulator's, so light and dark
    /// screenshots differ, and a `setup-<step>`
    /// screen reopens setup on that step while every other screen has setup done.
    @MainActor
    public static func prepare(_ context: ModelContext) {
        guard current != nil, let athlete = Profile(context: context).current() else { return }
        Profile(context: context).preferences(of: athlete).appearance = appearance ?? .system
        athlete.setupStep = page(in: "setup").flatMap(SetupStep.init(rawValue:))
        Diagnostics.attempt { try context.save() }
    }
}
