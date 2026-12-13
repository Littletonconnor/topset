import Foundation

/// The daily Home check-in, set up in the lifter's own AI app. Topset never
/// runs a model: the AI's app wakes on its own schedule, asks Topset what is
/// due, and posts to Home only when something is.
extension AIClient {
    /// How this app runs the check-in each morning (checked 13 Dec 2026).
    public enum ScheduleStyle: Sendable {
        /// Asked in a chat, the app makes the scheduled task itself: the
        /// link opens a new chat with the request typed in.
        case askInChat
        /// Its scheduled tasks can't reach connectors, so the lifter asks in
        /// a chat instead, whenever they like.
        case askWhenYouLike
        /// The lifter pastes the check-in into the app's own task scheduler.
        case pasteIntoTask
    }

    /// Claude and ChatGPT make a scheduled task from a chat request, and
    /// their tasks use connectors. Gemini's scheduled actions can't use
    /// custom apps. Grok Build and others: paste into their scheduler.
    public var scheduleStyle: ScheduleStyle {
        switch self {
        case .claude, .chatgpt: .askInChat
        case .gemini: .askWhenYouLike
        case .cursor, .other: .pasteIntoTask
        }
    }

    /// What the check-in does each run, as the scheduled task's instructions.
    public static let homeCheckTask =
        "Run my Topset home check. Call get_home_context from the Topset connector. If nothing is due, stop. "
        + "Otherwise follow the Topset home_check steps: post or update at most one finding on my Topset Home "
        + "for each item due, and only what is new and earned by my data."

    /// What the setup button types in, or what Copy copies.
    public var homeCheckSetupPrompt: String {
        switch scheduleStyle {
        case .askInChat:
            "Schedule a task named \"Topset home check\" that runs every day at 7 AM, with these instructions: "
                + "\"\(Self.homeCheckTask)\" Then run it once now so I can see it work."
        case .askWhenYouLike, .pasteIntoTask:
            Self.homeCheckTask
        }
    }

    /// "Set up in Claude"; "Copy and open Gemini"; "Copy check-in".
    public var homeCheckButtonTitle: String {
        switch scheduleStyle {
        case .askInChat: String(localized: "Set up in \(name)")
        case .askWhenYouLike: String(localized: "Copy and open \(name)")
        case .pasteIntoTask: String(localized: "Copy check-in")
        }
    }

    /// Where the setup button goes, with the prompt typed in where it can be.
    public var homeCheckURL: URL? {
        askURL(prompt: homeCheckSetupPrompt)
    }

    /// The steps under the app's name, each a title and one line.
    public var homeCheckSteps: [(title: String, detail: String)] {
        switch scheduleStyle {
        case .askInChat:
            [
                (
                    String(localized: "Tap Set up in \(name)"),
                    String(localized: "A new chat opens with the request typed in. Send it.")
                ),
                (
                    self == .claude ? String(localized: "Choose Schedule") : String(localized: "Check the task"),
                    self == .claude
                        ? String(
                            localized: "Claude shows the task: every day at 7 AM. Change the time there if you like.")
                        : String(localized: "ChatGPT adds it under Tasks: every day at 7 AM. Change the time there.")
                ),
                (
                    String(localized: "Let it use Topset"),
                    String(localized: "Allow Topset's tools when \(name) asks, so the task runs while you're away.")
                ),
            ]
        case .askWhenYouLike:
            [
                (
                    String(localized: "Ask in a chat"),
                    String(
                        localized: "Gemini can't reach Topset from a schedule yet. Paste the check-in when you like.")
                ),
                (
                    String(localized: "It posts what's due"),
                    String(localized: "Gemini asks Topset what's due and posts it on Home.")
                ),
            ]
        case .pasteIntoTask:
            [
                (
                    String(localized: "Copy the check-in"),
                    String(localized: "It's what the task does each run.")
                ),
                (
                    String(localized: "Make a daily task"),
                    String(localized: "In \(name), make a task that runs each morning and paste it in.")
                ),
                (
                    String(localized: "Let it use Topset"),
                    String(localized: "Allow Topset's tools, so the task runs while you're away.")
                ),
            ]
        }
    }
}
