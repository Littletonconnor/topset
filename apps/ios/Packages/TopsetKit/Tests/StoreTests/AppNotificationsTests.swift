import Foundation
import Testing
import UserNotifications

@testable import Contracts
@testable import Store

@Suite("App notifications")
struct AppNotificationsTests {
    @Test("a draft names its AI and opens its review")
    func draft() {
        let message = AppNotifications.draft(author: "Claude", title: "Swap incline for flat", proposalID: "pro_1")
        #expect(message.title == "Claude drafted a change")
        #expect(message.link == "topset://proposals/pro_1")
    }

    @Test("still running names the workout and where to pick up")
    func stillRunning() {
        let message = AppNotifications.stillRunning(workout: "Upper B", next: "Barbell Row")
        #expect(message.title == "Upper B is still running")
        #expect(message.body == "Finish it, or pick up at Barbell Row.")
        #expect(message.link == "topset://workout")
        #expect(
            AppNotifications.stillRunning(workout: "Upper B", next: nil).body
                == "Finish it, or keep going where you left off.")
    }

    @Test("still running offers Finish and Keep going once there is a workout to save")
    func stillRunningButtons() {
        let running = AppNotifications.content(
            of: AppNotifications.stillRunning(workout: "Upper B", next: nil, finishing: "ses_1"))
        #expect(running.categoryIdentifier == AppNotifications.runningCategory.identifier)
        #expect(AppNotifications.runningCategory.actions.map(\.title) == ["Finish", "Keep going"])
        #expect(AppNotifications.workoutID(from: running) == "ses_1")
        let empty = AppNotifications.content(of: AppNotifications.stillRunning(workout: "Upper B", next: nil))
        #expect(empty.categoryIdentifier.isEmpty)
        #expect(AppNotifications.workoutID(from: empty) == nil)
    }

    @Test("the weekly summary leads with the AI's headline when there is one")
    func weekly() {
        #expect(AppNotifications.weekly(workouts: 3, sets: 42, headline: nil).title == "Your week")
        let led = AppNotifications.weekly(workouts: 3, sets: 42, headline: "Every lift moved up")
        #expect(led.title == "Every lift moved up")
        #expect(led.body == "3 workouts, 42 sets this week.")
        #expect(AppNotifications.weekly(workouts: 1, sets: 1, headline: nil).body == "1 workout, 1 set this week.")
    }
}

extension AppNotificationsTests {
    @Test("a challenge's result keeps who won for its page, which the notification opens")
    func challengeResult() {
        let result = ChallengeResultRecord(
            challengeID: "chl_1", kind: .week, exerciseID: nil, from: "2026-12-14", to: "2026-12-20", outcome: .won,
            trophies: [],
            members: [
                ResultMemberRecord(athleteID: "ath_me", displayName: "Sam", me: true, score: 300, outcome: .won),
                ResultMemberRecord(athleteID: "ath_a", displayName: "Alex Kim", me: false, score: 200, outcome: .lost),
            ])
        let message = AppNotifications.challengeResult(result)
        #expect(message.title == "Your challenge with Alex is over")
        #expect(message.body == "See how it went.")
        #expect(message.link == "topset://results/chl_1:week:2026-12-14")
    }
}
