import Contracts
import Foundation
import Store
import Testing
import Training

@testable import Settings

@MainActor
@Suite("Settings screen")
struct SettingsScreenTests {
    @Test("sync status reads in plain words")
    func syncText() {
        #expect(SettingsScreen.text(for: .waitingForAccount) == "On this phone only")
        #expect(SettingsScreen.text(for: .upToDate) == "Up to date")
        #expect(SettingsScreen.syncFooter(for: .waitingForAccount).hasPrefix("Sign in to back up"))
        #expect(SettingsScreen.syncFooter(for: .pending(1)).hasPrefix("Logging works offline"))
        #expect(SettingsScreen.text(for: .pending(1)) == "Sending 1 change")
        #expect(SettingsScreen.text(for: .pending(3)) == "Sending 3 changes")
        #expect(SettingsScreen.text(for: .pending(1), trouble: .offline) == "1 change sends when you’re online")
        #expect(SettingsScreen.text(for: .pending(2), trouble: .refused) == "A change didn’t go through")
        #expect(SettingsScreen.text(for: .needsSignIn) == "Sign in again to sync")
        let now = Date.now
        #expect(
            SettingsScreen.text(for: .upToDate, syncedAt: now.addingTimeInterval(-20), now: now) == "Synced just now")
        #expect(
            SettingsScreen.text(for: .upToDate, syncedAt: now.addingTimeInterval(-600), now: now).hasPrefix("Synced "))
    }

    @Test("the example goal is a weight in the lifter's own unit")
    func goalExample() {
        #expect(SettingsScreen.goalExample(.pounds) == "Bench 275 by summer")
        #expect(SettingsScreen.goalExample(.kilograms) == "Bench 125 by summer")
    }

    @Test("the notifications row says Off once nothing is sent, and nothing before")
    func notificationsValue() {
        let preferences = Preferences()
        preferences.notifyAIDrafts = true
        #expect(SettingsScreen.notificationsValue(preferences) == nil)
        preferences.notifyAIDrafts = false
        preferences.notifyWeeklySummary = false
        preferences.notifyChallengeResults = false
        preferences.notifyReminder = false
        #expect(SettingsScreen.notificationsValue(preferences) == "Off")
    }

    @Test("Your data speaks up only when something needs the lifter")
    func syncValue() {
        #expect(SettingsScreen.syncValue(.needsSignIn, trouble: nil) == "Sign in again")
        #expect(SettingsScreen.syncValue(.pending(2), trouble: .refused) == "Not all saved")
        #expect(SettingsScreen.syncValue(.pending(2), trouble: .offline) == nil)
        #expect(SettingsScreen.syncValue(.upToDate, trouble: nil) == nil)
    }

    @Test("the line under the name says the goal in words, or asks for it")
    func goalLine() {
        #expect(SettingsScreen.goalLine(.muscle, days: 4) == "Building muscle, 4\u{A0}days\u{A0}a\u{A0}week")
        #expect(SettingsScreen.goalLine(.strength, days: 1) == "Getting stronger, 1\u{A0}day\u{A0}a\u{A0}week")
        #expect(SettingsScreen.goalLine(.general, days: 0) == "Getting fitter")
        #expect(SettingsScreen.goalLine(nil, days: 0) == "Add your goal and experience")
    }

    @Test("the profile row reads the goal, experience and training days")
    func profileSummary() {
        #expect(
            SettingsScreen.profileSummary(goal: .muscle, experience: .intermediate, days: 4)
                == "Muscle · 1–3 years · 4 days a week")
        #expect(
            SettingsScreen.profileSummary(goal: .strength, experience: .new, days: 1)
                == "Strength · Under a year · 1 day a week")
        #expect(
            SettingsScreen.profileSummary(goal: .general, experience: .advanced, days: 0)
                == "General fitness · 3+ years")
        #expect(
            SettingsScreen.profileSummary(goal: nil, experience: nil, days: 0) == "Add your goal and experience")
    }

    @Test("connections are named, then counted past two")
    func connectionsValue() {
        #expect(SettingsScreen.connectionsValue([]) == nil)
        let two = [AIConnection(client: .claude), AIConnection(client: .chatgpt)]
        #expect(SettingsScreen.connectionsValue([two[0]]) == "Claude")
        #expect(SettingsScreen.connectionsValue(two) == "Claude and ChatGPT")
        #expect(SettingsScreen.connectionsValue(two + [AIConnection(client: .claude)]) == "3")
    }

    @Test("the Body row shows the latest weight, else the waist, else nothing")
    func bodyValue() {
        #expect(SettingsScreen.bodyValue([], unit: .pounds) == nil)
        let weight = BodyMetric(
            MetricRecord(type: .bodyweightLb, value: 182.4, measuredAt: .now, localDate: "2026-12-14"), at: .now)
        let waist = BodyMetric(
            MetricRecord(type: .waistIn, value: 33.5, measuredAt: .now, localDate: "2026-12-14"), at: .now)
        #expect(SettingsScreen.bodyValue([weight, waist], unit: .pounds) == "182.4 lb")
        #expect(SettingsScreen.bodyValue([waist], unit: .pounds) == "33.5 in")
    }
}
