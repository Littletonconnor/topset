import Store
import SwiftUI
import Testing

extension WholeAppTests {
    /// The free week, and what stays open to a lifter who isn't paying.
    @MainActor
    @Suite("Paying", .serialized)
    struct Paying {
        @Test("the free week page says what it costs, takes a code, and leaves export and the account open")
        func freeWeek() async throws {
            let app = try OpenApp("just-signed-up", on: "membership-week")
            await app.reading.settle(limit: 20)
            let words = app.reading.words
            for line in ["Your first week is free", "$24.99", "$3.99", "Have a code?", "Start my free week", "Restore"]
            {
                #expect(words.contains(line), "No \(line) in \(words)")
            }
            #expect(!words.contains("Get set up"))
            #expect(await app.problems() == [])
            for (row, title) in [("Export your training", "In this file"), ("Account", "Delete my data")] {
                let button = await app.button(saying: row)
                button?.tap()
                await app.reading.settle(limit: 20)
                #expect(app.reading.words.contains(title), "\(row) didn't open: \(app.reading.words)")
                #expect(await app.problems() == [])
            }
            await app.close()
        }

        @Test("when it ends, the page counts what they kept and asks them to subscribe")
        func over() async throws {
            let app = try OpenApp("week3", on: "membership-over")
            await app.reading.settle(limit: 20)
            #expect(app.reading.words.contains("Subscribe"))
            #expect(app.reading.words.contains { $0.hasSuffix("kept") })
            #expect(await app.problems() == [])
            await app.close()
        }

        @Test("payment is off until launch: nobody sees the page or a plan in You")
        func off() async throws {
            let app = try OpenApp("week3", on: "you")
            await app.reading.settle(limit: 20)
            #expect(!app.reading.words.contains("Your plan"))
            #expect(!app.reading.words.contains("Subscribe"))
            await app.close()
        }
    }
}
