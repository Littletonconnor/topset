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

    @Test("the notifications row lists what is on, or says Off")
    func notificationsSummary() {
        #expect(
            SettingsScreen.notificationsSummary(drafts: true, reminders: false, weekly: false, challenges: false)
                == "Drafts")
        #expect(
            SettingsScreen.notificationsSummary(drafts: true, reminders: true, weekly: true, challenges: true)
                == "Reminders, weekly summary, challenge results, drafts")
        #expect(
            SettingsScreen.notificationsSummary(drafts: false, reminders: false, weekly: false, challenges: true)
                == "Challenge results")
        #expect(
            SettingsScreen.notificationsSummary(drafts: false, reminders: false, weekly: false, challenges: false)
                == "Off")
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

    @Test("the training row reads the rule and when RPE is asked")
    func trainingSummary() {
        let preferences = Preferences()
        #expect(SettingsScreen.trainingSummary(preferences) == "Add reps, then weight · RPE on working sets")
        preferences.progression = .fixed
        preferences.rpePrompt = .never
        #expect(SettingsScreen.trainingSummary(preferences) == "Fixed · no RPE")
    }

    @Test("the sounds row reads the haptics level and the sounds switch")
    func soundsSummary() {
        let preferences = Preferences()
        #expect(SettingsScreen.soundsSummary(preferences) == "Full haptics · Sounds on")
        preferences.haptics = .minimal
        preferences.sounds = false
        #expect(SettingsScreen.soundsSummary(preferences) == "Minimal haptics · Sounds off")
    }

    @Test("connections list by name, or say there are none")
    func connectionsSummary() {
        #expect(SettingsScreen.connectionsSummary([]) == "Claude, ChatGPT and others")
        let names = SettingsScreen.connectionsSummary([AIConnection(client: .claude), AIConnection(client: .chatgpt)])
        #expect(names == "Claude and ChatGPT connected")
    }

    @Test("the Body row shows the latest weight and waist, or what it holds")
    func bodySummary() {
        #expect(SettingsScreen.bodySummary([], unit: .pounds) == "Weight, measurements, photos")
        let weight = BodyMetric(
            MetricRecord(type: .bodyweightLb, value: 182.4, measuredAt: .now, localDate: "2026-12-14"), at: .now)
        let waist = BodyMetric(
            MetricRecord(type: .waistIn, value: 33.5, measuredAt: .now, localDate: "2026-12-14"), at: .now)
        #expect(SettingsScreen.bodySummary([weight, waist], unit: .pounds) == "182.4 lb · waist 33.5 in")
    }
}
