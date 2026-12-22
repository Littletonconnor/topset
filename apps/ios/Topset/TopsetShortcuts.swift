import Activities
import AppIntents

/// What Siri, Spotlight and the Shortcuts app offer with no setup. iOS reads
/// these phrases from the app itself, so they live in the app target; the
/// intents are in `Activities`. Apple asks for the app's name in every phrase.
nonisolated struct TopsetShortcuts: AppShortcutsProvider {
    static var shortcutTileColor: ShortcutTileColor { .blue }

    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: StartWorkoutIntent(),
            phrases: [
                "Start my \(.applicationName) workout",
                "Start my workout in \(.applicationName)",
                "Start my workout with \(.applicationName)",
                "Start today's workout in \(.applicationName)",
                "Start a workout in \(.applicationName)",
                "Start a \(.applicationName) workout",
            ],
            shortTitle: "Start workout",
            systemImageName: "dumbbell.fill"
        )
        AppShortcut(
            intent: LogSetIntent(),
            phrases: [
                "Log my set in \(.applicationName)",
                "Log my set with \(.applicationName)",
                "Log my next set in \(.applicationName)",
                "Log a set in \(.applicationName)",
                "Log my \(.applicationName) set",
            ],
            shortTitle: "Log next set",
            systemImageName: "checkmark.circle.fill"
        )
        AppShortcut(
            intent: StartRestIntent(),
            phrases: [
                "Start my rest in \(.applicationName)",
                "Start rest in \(.applicationName)",
                "Start my \(.applicationName) rest timer",
            ],
            shortTitle: "Start rest",
            systemImageName: "timer"
        )
        AppShortcut(
            intent: SkipRestIntent(),
            phrases: [
                "Skip my rest in \(.applicationName)",
                "Skip rest in \(.applicationName)",
                "Skip my \(.applicationName) rest",
            ],
            shortTitle: "Skip rest",
            systemImageName: "forward.fill"
        )
    }
}
