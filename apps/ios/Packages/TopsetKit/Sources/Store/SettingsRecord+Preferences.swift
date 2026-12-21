import Contracts
import Foundation
import Training

extension SettingsRecord {
    /// What PUT /v1/settings sends for the lifter's preferences.
    init?(preferences: Preferences) {
        guard let id = SettingsID(rawValue: preferences.id) else { return nil }
        self.init(
            id: id,
            restCompoundS: min(600, max(15, preferences.restCompoundSeconds)),
            restAccessoryS: min(600, max(15, preferences.restAccessorySeconds)),
            restAutostart: preferences.restAutostart,
            rpePrompt: preferences.rpePrompt.rawValue,
            progressionKind: preferences.progression.rawValue,
            steps: Steps(
                barbell: preferences.stepBarbellLb, dumbbell: preferences.stepDumbbellLb,
                machine: preferences.stepMachineLb, cable: preferences.stepCableLb),
            suggestWarmups: preferences.suggestWarmups,
            keepAwake: preferences.keepAwake,
            appearance: preferences.appearance.rawValue,
            haptics: preferences.haptics.rawValue,
            sounds: preferences.sounds,
            notify: Notify(
                restDone: preferences.notifyRestDone,
                aiDrafts: preferences.notifyAIDrafts,
                reminder: preferences.notifyReminder,
                reminderTime: preferences.reminderMinutes.map(Self.localTime(minutes:)),
                stillRunning: preferences.notifyStillRunning,
                newBests: preferences.notifyNewBests,
                weeklySummary: preferences.notifyWeeklySummary,
                challengeResults: preferences.notifyChallengeResults
            ),
            liveActivity: preferences.liveActivity,
            units: preferences.units.rawValue
        )
    }

    /// "07:30" for 450 minutes after midnight.
    static func localTime(minutes: Int) -> String {
        let clamped = min(24 * 60 - 1, max(0, minutes))
        let hours = clamped / 60
        let rest = clamped % 60
        return "\(hours < 10 ? "0" : "")\(hours):\(rest < 10 ? "0" : "")\(rest)"
    }
}
