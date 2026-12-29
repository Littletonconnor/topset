import Store
import SwiftData
import SwiftUI
import Testing

@testable import History

/// Cardio draws from the phone's own database, whatever Apple Health is doing.
@MainActor
@Suite("Cardio loading")
struct CardioLoadingTests {
    @Test("Cardio shows without waiting for Apple Health to answer about steps")
    func neverWaitsForHealth() async throws {
        let container = try TopsetStore.makeContainer(inMemory: true)
        let silent = StepsAccess {
            try? await Task.sleep(for: .seconds(60))
            return false
        } ask: {
        }
        let reading = ScreenReading(
            CardioScreen().environment(\.stepsAccess, silent).modelContainer(container))
        #expect(await reading.settle())
        #expect(reading.words.contains { $0.hasPrefix("Start one from Train") })
        await reading.close()
    }
}
