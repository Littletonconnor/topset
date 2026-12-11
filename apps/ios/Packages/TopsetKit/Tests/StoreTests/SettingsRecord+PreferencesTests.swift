import Contracts
import Foundation
import SwiftData
import Testing

@testable import Store

@MainActor
@Suite("Settings record from preferences")
struct SettingsRecordPreferencesTests {
    @Test("a reminder at 7:30 is sent as 07:30, and none as null")
    func reminder() throws {
        let preferences = Preferences()
        preferences.reminderMinutes = 450
        #expect(SettingsRecord(preferences: preferences)?.notify.reminderTime == "07:30")
        preferences.reminderMinutes = nil
        #expect(SettingsRecord(preferences: preferences)?.notify.reminderTime == nil)
    }

    @Test("the progression rule travels as its kind")
    func progression() {
        let preferences = Preferences()
        preferences.progression = .fixed
        #expect(SettingsRecord(preferences: preferences)?.progressionKind == "fixed")
    }
}
