import Contracts
import Foundation
import UserNotifications

/// The app's own notifications: an AI's draft waiting,
/// a workout left running, Sunday's weekly summary and a challenge's result. Each has its switch
/// in Settings › Notifications and asks nothing of the server. The bedtime reminder has none: the
/// lifter asks for it, and it stops after a week. Drafts are
/// reviewed in the app, so no notification carries an Accept. New bests send
/// none: they show on the workout summary, where the lifter already is.
public enum AppNotifications {
    static let stillRunningID = "workout-still-running"
    static let weeklySummary = "weekly-summary"
    private static let bedPrefix = "bed-"
    /// A workout open this long without a set is probably forgotten.
    static let stillRunningAfter: TimeInterval = 3 * 3600

    /// What one notification says, kept apart from posting it so it can be tested.
    public struct Message: Equatable, Sendable {
        public var title: String
        public var body: String
        /// The topset:// link a tap opens.
        public var link: String?
        /// The running workout its Finish and Keep going buttons act on; nil shows neither.
        public var workoutID: String?
    }

    // MARK: Messages

    /// "Claude drafted a change", with the draft's title.
    public static func draft(author: String, title: String, proposalID: String) -> Message {
        Message(
            title: String(localized: "\(author) drafted a change"), body: title,
            link: "topset://proposals/\(proposalID)")
    }

    /// "Upper B is still running" / "Finish it, or pick up at Barbell Row."
    /// With `finishing`, the workout's id, it offers Finish and Keep going.
    public static func stillRunning(workout: String, next exercise: String?, finishing id: String? = nil) -> Message {
        Message(
            title: String(localized: "\(workout) is still running"),
            body: exercise.map { String(localized: "Finish it, or pick up at \($0).") }
                ?? String(localized: "Finish it, or keep going where you left off."),
            link: "topset://workout", workoutID: id)
    }

    /// Sunday's summary. With an AI's latest check-in, its headline leads.
    public static func weekly(workouts: Int, sets: Int, headline: String?) -> Message {
        let trained = workouts == 1 ? String(localized: "1 workout") : String(localized: "\(workouts) workouts")
        let done = sets == 1 ? String(localized: "1 set") : String(localized: "\(sets) sets")
        let numbers =
            workouts == 0
            ? String(localized: "No workouts logged this week.")
            : String(localized: "\(trained), \(done) this week.")
        guard let headline, !headline.isEmpty else {
            return Message(title: String(localized: "Your week"), body: numbers, link: "topset://reports")
        }
        return Message(title: headline, body: numbers, link: "topset://reports")
    }

    /// "Your workouts challenge with Alex is over" / "See how it went.": the outcome
    /// waits for the result page.
    public static func challengeResult(_ result: ChallengeResultRecord) -> Message {
        Message(
            title: ChallengeArrival.title(result), body: String(localized: "See how it went."),
            link: "topset://results/\(result.id)")
    }

    /// "In bed by 10:45 PM" / "Up at 6:30 AM."
    static func bed(_ bedtime: Bedtime) -> Message {
        Message(
            title: CoachText.inBed(bedtime),
            body: String(localized: "Up at \(CoachText.clock(bedtime.wake))."),
            link: nil)
    }

    // MARK: Posting

    /// Each of the next seven evenings, half an hour before bed, in place of any set before.
    static func remindOfBed(_ bedtime: Bedtime, now: Date) {
        dropBed()
        let content = content(of: bed(bedtime))
        for (index, date) in bedtime.reminders(from: now).enumerated() {
            let when = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: date)
            center?.add(
                UNNotificationRequest(
                    identifier: "\(bedPrefix)\(index)", content: content,
                    trigger: UNCalendarNotificationTrigger(dateMatching: when, repeats: false)))
        }
    }

    static func dropBed() {
        center?.removePendingNotificationRequests(withIdentifiers: (0..<Bedtime.nights).map { "\(bedPrefix)\($0)" })
    }

    /// Says a challenge's result is in, once, if the lifter wants those.
    public static func challengeEnded(_ message: Message, id: String, enabled: Bool) {
        guard enabled else { return }
        post(message, id: "result-\(id)", after: nil)
    }

    /// Shows a draft that just arrived, if the lifter wants those.
    public static func draftArrived(_ message: Message, id: String, enabled: Bool) {
        guard enabled else { return }
        post(message, id: "draft-\(id)", after: nil)
    }

    /// Reminds the lifter of a workout still open hours after it started;
    /// moved on with each set, and taken back when it ends.
    public static func followWorkout(_ message: Message?, lastActivity: Date?, enabled: Bool, now: Date = .now) {
        // Runs with every set logged, and iOS answers each call from another
        // process: in turn off the main thread, so the tap never waits on it.
        queue.async {
            center?.removePendingNotificationRequests(withIdentifiers: [stillRunningID])
            guard enabled, let message, let lastActivity else { return }
            let fireIn = lastActivity.addingTimeInterval(stillRunningAfter).timeIntervalSince(now)
            post(message, id: stillRunningID, after: max(60, fireIn))
        }
    }

    private static let queue = DispatchQueue(label: "app.topset.notifications", qos: .userInitiated)

    /// Schedules the week's summary with its numbers so far, in place of the one set before.
    static func scheduleWeekly(_ message: Message, at date: Date) {
        dropWeekly()
        let content = content(of: message)
        // A summary can wait: no sound, no lit screen.
        content.interruptionLevel = .passive
        content.sound = nil
        let when = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: date)
        let trigger = UNCalendarNotificationTrigger(dateMatching: when, repeats: false)
        center?.add(UNNotificationRequest(identifier: weeklySummary, content: content, trigger: trigger))
    }

    static func dropWeekly() {
        center?.removePendingNotificationRequests(withIdentifiers: [weeklySummary])
    }

    /// The notification center, only inside the app: elsewhere, such as the
    /// test runner, `current()` raises an exception and ends the process.
    private static var center: UNUserNotificationCenter? {
        Bundle.main.bundleURL.pathExtension == "app" ? .current() : nil
    }

    static func content(of message: Message) -> UNMutableNotificationContent {
        let content = UNMutableNotificationContent()
        content.title = message.title
        content.body = message.body
        content.sound = .default
        if let link = message.link { content.userInfo = ["link": link] }
        if let id = message.workoutID {
            content.categoryIdentifier = stillRunningCategory
            content.userInfo[workoutKey] = id
        }
        return content
    }

    private static func post(_ message: Message, id: String, after seconds: TimeInterval?) {
        let trigger = seconds.map { UNTimeIntervalNotificationTrigger(timeInterval: max(1, $0), repeats: false) }
        center?.add(UNNotificationRequest(identifier: id, content: content(of: message), trigger: trigger))
    }
}
