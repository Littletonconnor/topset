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
            StepDaysFile().remove()
            KeptValues().forget()
            forgetAccount()
        #endif
    }

    #if DEBUG
        /// The session outlives the database, wherever it is kept: left in, the last lifter's account would sync
        /// over the next one's.
        static func forgetAccount() {
            KeychainVault().clear()
            TestVault().clear()
        }
    #endif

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

    /// Who a workout link names when the tour opens one: `workout-sender` someone to ask,
    /// `workout-sender-asked` one asked already. Nil otherwise.
    static var workoutSender: SyncService.SenderLookup? {
        switch current {
        case "workout-sender": .found(.init(firstName: "Riley", standing: .stranger))
        case "workout-sender-asked": .found(.init(firstName: "Riley", standing: .asked))
        default: nil
        }
    }

    /// What a program link finds when the tour opens one: `shared-program` a friend's to start,
    /// `shared-program-dead` one no longer shared. Nil otherwise.
    @MainActor
    static var sharedProgram: SyncService.SharedProgramLookup? {
        switch current {
        case "shared-program": .found(DemoFriends(now: .now).sharedProgram)
        case "shared-program-dead": .dead
        default: nil
        }
    }

    /// Where the lifter stands when the tour opens a page about paying: `membership-week`, `membership-over`, and
    /// Your plan on `settings-plan`, `-plan-paying`, `-plan-failed` and `-plan-gift`. Nil otherwise.
    static var membership: MembershipRecord? {
        let days: (Double) -> Date = { .now.addingTimeInterval($0 * 86_400) }
        return switch current {
        case "membership-week": .init(state: .none)
        case "membership-over": .init(state: .ended, plan: .yearly, until: days(-1))
        case "settings-plan": .init(state: .free, plan: .yearly, until: days(4), renews: true)
        case "settings-plan-paying": .init(state: .paying, plan: .yearly, until: days(200), renews: true)
        case "settings-plan-failed": .init(state: .paymentFailed, plan: .yearly, until: days(12), renews: true)
        case "settings-plan-gift": .init(state: .free)
        default: nil
        }
    }

    /// The AI a `guide-draft` launch names, as the seeded lifters have none connected.
    public static var guideAI: String? { page(in: "guide") == "draft" ? "Claude" : nil }

    /// Makes the seeded lifter match the screen: appearance follows the
    /// launch's pinned appearance, or the simulator's, so light and dark
    /// screenshots differ.
    @MainActor
    public static func prepare(_ context: ModelContext) {
        guard current != nil, let athlete = Profile(context: context).current() else { return }
        Profile(context: context).preferences(of: athlete).appearance = appearance ?? .system
        Diagnostics.attempt { try context.save() }
    }
}
