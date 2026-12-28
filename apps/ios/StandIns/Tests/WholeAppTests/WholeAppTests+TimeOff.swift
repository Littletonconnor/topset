import SwiftUI
import Testing

extension WholeAppTests {
    /// Ten days off with a week missed: Today asks once which week to go on from.
    @MainActor
    @Suite("Time off", .serialized)
    struct TimeOffAsks {
        @Test("picking up shows week 3's workout, and Undo asks again")
        func pickUp() async throws {
            let app = try OpenApp("time-off", on: "home")
            let pick = try #require(await app.button(saying: "Pick up at week 3"))
            #expect(app.reading.words.contains("Week 3 isn’t finished"))
            #expect(!app.reading.buttons.contains { $0.words.hasPrefix("Start ") })
            pick.tap()
            _ = try #require(await app.button(saying: "Start "))
            #expect(app.reading.words.contains { $0.lowercased().contains("week 3 of ") })
            #expect(!app.reading.buttons.contains { $0.words.contains("Pick up at") })
            try #require(await app.button(saying: "Undo")).tap()
            _ = try #require(await app.button(saying: "Pick up at week 3"))
            #expect(await app.problems().isEmpty)
            await app.close()
        }

        @Test("going on shows week 5's workout and asks nothing more")
        func goOn() async throws {
            let app = try OpenApp("time-off", on: "home")
            try #require(await app.button(saying: "Go on to week 5")).tap()
            _ = try #require(await app.button(saying: "Start "))
            #expect(app.reading.words.contains { $0.lowercased().contains("week 5 of ") })
            #expect(!app.reading.buttons.contains { $0.words.contains("Pick up at") })
            #expect(await app.problems().isEmpty)
            await app.close()
        }
    }
}
