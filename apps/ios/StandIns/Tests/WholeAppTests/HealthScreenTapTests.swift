import Contracts
import Foundation
import Store
import SwiftData
import SwiftUI
import Testing
import Training

@testable import Settings

/// Tapping You › Health and wearables shows something every time, whatever Apple Health is doing.
@MainActor
@Suite("Health and wearables taps")
struct HealthScreenTapTests {
    /// What Health has been asked, standing in for iOS.
    private final class Asked {
        var times = 0
    }

    @Test("allowing Health shows what came in, without leaving the page")
    func allowing() async throws {
        let container = try TopsetStore.makeContainer(inMemory: true)
        let asked = Asked()
        let permissions = SystemPermissions(
            requestHealth: { asked.times += 1 }, requestNotifications: { false }, notificationsAllowed: { false },
            healthNeedsAsking: { asked.times == 0 },
            healthRead: {
                // Health has nothing to hand over until the lifter has answered.
                guard asked.times == 1 else { return }
                WorkoutLog(context: container.mainContext).logRun(
                    RunEntry(
                        exerciseID: "outdoor-run", startedAt: .now.addingTimeInterval(-7200), metres: 5000,
                        seconds: 1800, detail: nil, health: ("run-1", "Garmin")))
            })
        let reading = ScreenReading(HealthScreen(permissions: permissions).modelContainer(container))
        #expect(await reading.settle())
        try #require(reading.buttons.first { $0.words.contains("Allow Apple Health") }).tap()
        #expect(await reading.settle())
        #expect(reading.words.contains("Garmin"))
        #expect(reading.words.contains("Connect another"))
        #expect(!reading.words.contains("Allow Apple Health"))
        await reading.close()
    }

    @Test("Connect a wearable opens its steps on the tap, with Health slow to answer")
    func connecting() async throws {
        let container = try TopsetStore.makeContainer(inMemory: true)
        let permissions = SystemPermissions(
            requestHealth: {}, requestNotifications: { false }, notificationsAllowed: { false },
            healthNeedsAsking: {
                try? await Task.sleep(for: .seconds(60))
                return false
            })
        let reading = ScreenReading(HealthScreen(permissions: permissions).modelContainer(container))
        #expect(await reading.settle())
        try #require(reading.buttons.first { $0.words.contains("Connect a wearable") }).tap()
        #expect(await reading.settle())
        #expect(reading.words.contains("Start a workout on your watch"))
        await reading.close()
    }
}
