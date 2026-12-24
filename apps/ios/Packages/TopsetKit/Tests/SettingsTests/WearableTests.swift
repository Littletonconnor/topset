import Foundation
import Store
import Testing

@testable import Settings

@Suite("Connect a wearable")
struct WearableTests {
    @Test("every wearable has two or three short steps that end in Topset")
    func steps() throws {
        for wearable in Wearable.allCases {
            #expect((2...3).contains(wearable.steps.count))
            let last = try #require(wearable.steps.last)
            #expect(String(localized: last.detail).contains("Topset"))
            #expect(wearable.steps.allSatisfy { String(localized: $0.title).count <= 32 })
        }
    }

    @Test("a connected one goes by the name the menu gives it")
    func names() {
        #expect(RunSources.title("Google Health") == String(localized: Wearable.fitbit.name))
        #expect(RunSources.title("Connect") == String(localized: Wearable.garmin.name))
        #expect(RunSources.title("WHOOP") == String(localized: Wearable.whoop.name))
        #expect(RunSources.title("Sam's Apple Watch") == String(localized: Wearable.appleWatch.name))
    }
}
