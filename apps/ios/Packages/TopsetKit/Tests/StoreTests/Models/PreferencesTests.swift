import Contracts
import Store
import Testing
import Training

@Suite("Preferences")
struct PreferencesTests {
    @Test("defaults: double progression, RPE on working sets, follows the phone's appearance, reminders off")
    func defaults() {
        let preferences = Preferences()
        #expect(preferences.progressionRule == .double())
        #expect(preferences.planProgression == .double())
        #expect(preferences.rpePrompt == .working)
        #expect(preferences.appearance == .system)
        #expect(preferences.restAutostart)
        #expect(!preferences.notifyReminder && preferences.reminderMinutes == nil)
        #expect(!preferences.notifyWeeklySummary)
        #expect(preferences.steps == .standard)
    }

    @Test("each progression choice maps to the rule the math runs")
    func rules() {
        let preferences = Preferences()
        preferences.progression = .fixed
        #expect(preferences.progressionRule == .fixed)
        #expect(preferences.planProgression == .fixed)
        preferences.progression = .ai
        #expect(preferences.progressionRule == .ai())
    }
}
