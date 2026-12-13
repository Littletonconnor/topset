import Foundation
import Testing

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

    @Test("the weekly summary leads with the AI's headline when there is one")
    func weekly() {
        #expect(AppNotifications.weekly(workouts: 3, sets: 42, headline: nil).title == "Your week")
        let led = AppNotifications.weekly(workouts: 3, sets: 42, headline: "Every lift moved up")
        #expect(led.title == "Every lift moved up")
        #expect(led.body == "3 workouts, 42 working sets this week.")
    }
}
