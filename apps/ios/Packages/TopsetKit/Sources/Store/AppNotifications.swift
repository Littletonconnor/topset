import Foundation
import Training
import UserNotifications

/// The app's own notifications besides "Rest done": an AI's draft waiting,
/// a workout left running, new bests, and Sunday's weekly summary. Each has
/// its switch in Settings › Notifications and asks nothing of the server.
/// Drafts are reviewed in the app, so no notification carries an Accept.
public enum AppNotifications {
    static let stillRunning = "workout-still-running"
    static let weeklySummary = "weekly-summary"
    /// A workout open this long without a set is probably forgotten.
    static let stillRunningAfter: TimeInterval = 3 * 3600

    /// What one notification says, kept apart from posting it so it can be tested.
    public struct Message: Equatable, Sendable {
        public var title: String
        public var body: String
        /// The topset:// link a tap opens.
        public var link: String?
    }

    // MARK: Messages

    /// "Claude drafted a change", with the draft's title.
    public static func draft(author: String, title: String, proposalID: String) -> Message {
        Message(
            title: String(localized: "\(author) drafted a change"), body: title,
            link: "topset://proposals/\(proposalID)")
    }

    /// "New best: Bench Press 245 lb e1RM", one line per lift.
    public static func newBests(_ bests: [(name: String, best: PersonalBest)]) -> Message? {
        guard let first = bests.first else { return nil }
        let title =
            bests.count == 1
            ? String(localized: "New best: \(first.name)") : String(localized: "\(bests.count) new bests")
        let lines = bests.map { "\($0.name) · \(Self.pounds($0.best.e1rmLb)) lb e1RM from \($0.best.fromSet)" }
        return Message(title: title, body: lines.joined(separator: "\n"), link: nil)
    }

    /// Sunday's summary. With an AI's latest check-in, its headline leads.
    public static func weekly(workouts: Int, sets: Int, headline: String?) -> Message {
        let numbers =
            workouts == 0
            ? String(localized: "No workouts logged this week.")
            : String(localized: "\(workouts) workouts, \(sets) working sets this week.")
        guard let headline, !headline.isEmpty else {
            return Message(title: String(localized: "Your week"), body: numbers, link: "topset://reports")
        }
        return Message(title: headline, body: numbers, link: "topset://reports")
    }

    static func pounds(_ value: Double) -> String {
        value.rounded() == value ? String(Int(value)) : String(format: "%.1f", value)
    }

    // MARK: Posting

    /// Shows a draft that just arrived, if the lifter wants those.
    public static func draftArrived(_ message: Message, id: String, enabled: Bool) {
        guard enabled else { return }
        post(message, id: "draft-\(id)", after: nil)
    }

    /// Shows new bests from a finished workout, if the lifter wants those.
    public static func bests(_ message: Message?, enabled: Bool) {
        guard enabled, let message else { return }
        post(message, id: "bests-\(UUID().uuidString)", after: nil)
    }

    /// Reminds the lifter of a workout still open hours after it started;
    /// moved on with each set, and taken back when it ends.
    public static func followWorkout(lastActivity: Date?, enabled: Bool, now: Date = .now) {
        center?.removePendingNotificationRequests(withIdentifiers: [stillRunning])
        guard enabled, let lastActivity else { return }
        let fireIn = lastActivity.addingTimeInterval(stillRunningAfter).timeIntervalSince(now)
        let message = Message(
            title: String(localized: "Workout still running"),
            body: String(localized: "Finish it, or keep going where you left off."), link: "topset://workout")
        post(message, id: stillRunning, after: max(60, fireIn))
    }

    /// Schedules (or takes back) Sunday 6 PM's summary with this week's numbers.
    public static func scheduleWeekly(_ message: Message, enabled: Bool) {
        center?.removePendingNotificationRequests(withIdentifiers: [weeklySummary])
        guard enabled else { return }
        let content = content(of: message)
        // Sunday is weekday 1 in the Gregorian calendar.
        let when = DateComponents(hour: 18, minute: 0, weekday: 1)
        let trigger = UNCalendarNotificationTrigger(dateMatching: when, repeats: false)
        center?.add(UNNotificationRequest(identifier: weeklySummary, content: content, trigger: trigger))
    }

    /// The notification center, only inside the app: elsewhere, such as the
    /// test runner, `current()` raises an exception and ends the process.
    private static var center: UNUserNotificationCenter? {
        Bundle.main.bundleURL.pathExtension == "app" ? .current() : nil
    }

    private static func content(of message: Message) -> UNMutableNotificationContent {
        let content = UNMutableNotificationContent()
        content.title = message.title
        content.body = message.body
        content.sound = .default
        if let link = message.link { content.userInfo = ["link": link] }
        return content
    }

    private static func post(_ message: Message, id: String, after seconds: TimeInterval?) {
        let trigger = seconds.map { UNTimeIntervalNotificationTrigger(timeInterval: max(1, $0), repeats: false) }
        center?.add(UNNotificationRequest(identifier: id, content: content(of: message), trigger: trigger))
    }
}
