import SwiftData
import SwiftUI
import Testing

@testable import AppFeature
@testable import Store

extension WholeAppTests {
    /// A workout left running on another phone reaches this one after its tabs have opened.
    @MainActor
    @Suite("A running workout that came back", .serialized)
    struct Restored {
        @Test("it takes the bar above the tabs, where Today would otherwise have no way in")
        func takesTheBar() async throws {
            let phone = try TopsetStore.makeContainer(inMemory: true)
            DemoSeed.apply("mid-workout", to: phone.mainContext)
            let running = try #require(WorkoutLog(context: phone.mainContext).activeWorkout())
            running.status = .discarded
            try phone.mainContext.save()
            let app = try OpenApp("none", lifter: phone)
            await app.reading.settle(limit: 20)
            #expect(!app.reading.buttons.contains { $0.words.contains("Next · ") })

            app.sync.restoredSoFar = 0
            await app.reading.settle(limit: 20)
            running.status = .inProgress
            try phone.mainContext.save()
            app.sync.restoredSoFar = nil
            let bar = try #require(await app.button(saying: "Next · "))
            bar.tap()
            #expect(await app.button(saying: "Minimize") != nil)
            await app.close()
        }
    }
}
