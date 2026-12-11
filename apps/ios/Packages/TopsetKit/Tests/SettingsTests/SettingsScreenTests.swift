import Store
import Testing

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
}
