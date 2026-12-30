import Store
import SwiftUI
import Testing

extension WholeAppTests {
    /// The lifts of a workout side by side, when two things open one at the same moment.
    @MainActor
    @Suite("Lift pages", .serialized)
    struct Pager {
        /// A tap opens a lift just as the pause after a finished one runs out and opens another.
        @Test("two lifts opened at once settle on one, with no swapping back and forth")
        func twoAtOnce() async throws {
            let app = try OpenApp(DemoSeed.Scenario.midWorkout.rawValue, on: "workout")
            await app.reading.settle(limit: 20)
            let lifts = app.reading.buttons.filter { $0.view == "LiftTile" }
            try #require(lifts.count > 1)
            let drawn = app.reading.draws
            lifts[1].tap()
            let second = Task {
                while app.reading.draws == drawn { await Task.yield() }
                lifts[0].tap()
            }
            #expect(await app.reading.settle(limit: 20))
            await second.value
            #expect(await app.reading.settle(limit: 20))
            await app.close()
        }
    }
}
