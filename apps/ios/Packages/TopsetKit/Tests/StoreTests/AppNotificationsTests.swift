import Foundation
import Testing
import Training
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

    @Test("a week's notification says the workouts done and what went up")
    func weekly() {
        var week = WeeklyCheckIn(
            programID: "prg_1", programName: "Upper Lower", week: 3, weeks: 6, firstDay: .now, lastDay: .now,
            daysDone: 3, daysPlanned: 4, goals: [], muscles: [])
        #expect(AppNotifications.weekly(week).title == "Your week is ready")
        #expect(AppNotifications.weekly(week).body == "3 of 4 workouts. See what to do next week.")
        week.gains = [
            .init(
                exerciseID: "back-squat", name: "Back Squat", start: GoalSet(loadLb: 250, reps: 5),
                now: GoalSet(loadLb: 255, reps: 5))
        ]
        #expect(AppNotifications.weekly(week).body == "3 of 4 workouts, and Back Squat went up")
        #expect(AppNotifications.weekly(week).link == "topset://reports")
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
