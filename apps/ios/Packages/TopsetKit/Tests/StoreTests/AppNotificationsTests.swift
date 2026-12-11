import Foundation
import Testing
import Training

@testable import Store

@Suite("App notifications")
struct AppNotificationsTests {
    @Test("a draft names its AI and opens its review")
    func draft() {
        let message = AppNotifications.draft(author: "Claude", title: "Swap incline for flat", proposalID: "pro_1")
        #expect(message.title == "Claude drafted a change")
        #expect(message.link == "topset://proposals/pro_1")
    }

    @Test("new bests list each lift in pounds, and none means no notification")
    func bests() {
        let best = PersonalBest(e1rmLb: 245, fromSet: "225 × 5 @ 8")
        let message = AppNotifications.newBests([(name: "Bench Press", best: best)])
        #expect(message?.title == "New best: Bench Press")
        #expect(message?.body == "Bench Press · 245 lb e1RM from 225 × 5 @ 8")
        #expect(AppNotifications.newBests([]) == nil)
    }

    @Test("the weekly summary leads with the AI's headline when there is one")
    func weekly() {
        #expect(AppNotifications.weekly(workouts: 3, sets: 42, headline: nil).title == "Your week")
        let led = AppNotifications.weekly(workouts: 3, sets: 42, headline: "Every lift moved up")
        #expect(led.title == "Every lift moved up")
        #expect(led.body == "3 workouts, 42 working sets this week.")
    }
}
