import SwiftUI
import Testing

extension WholeAppTests {
    /// Share, from the end of a workout.
    @MainActor
    @Suite("Share a finished workout", .serialized)
    struct Sharing {
        @Test("a tap that comes before the picture is drawn still sends it")
        func quickTap() async throws {
            let app = try OpenApp("mid-workout", on: "workout")
            await app.logEverySet()
            try #require(await app.button(saying: "Finish")).tap()
            try #require(await app.button(saying: "Share")).tap()
            try #require(await app.button(saying: "Copy")).tap()
            _ = try #require(await app.button(saying: "Copied"))
            #expect(await app.problems().isEmpty)
            await app.close()
        }
    }
}
