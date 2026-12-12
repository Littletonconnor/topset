import Contracts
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
        #expect(SettingsScreen.text(for: .pending(3)) == "3 changes waiting")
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
    }

    @Test("the training row reads the rule and when RPE is asked")
    func trainingSummary() {
        let preferences = Preferences()
        #expect(SettingsScreen.trainingSummary(preferences) == "Double progression · RPE on working sets")
        preferences.progression = .fixed
        preferences.rpePrompt = .never
        #expect(SettingsScreen.trainingSummary(preferences) == "Fixed · no RPE")
    }

    @Test("connections list by name, or say there are none")
    func connectionsSummary() {
        #expect(SettingsScreen.connectionsSummary([]) == "None yet")
        let names = SettingsScreen.connectionsSummary([AIConnection(client: .claude), AIConnection(client: .chatgpt)])
        #expect(names == "Claude and ChatGPT")
    }
}
