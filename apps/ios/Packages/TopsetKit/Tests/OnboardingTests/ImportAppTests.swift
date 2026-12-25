import Foundation
import HistoryFiles
import Testing

@testable import Onboarding

@MainActor
@Suite("Apps to import from")
struct ImportAppTests {
    @Test("every app Topset reads has three steps, a link and a store page")
    func complete() {
        #expect(Set(ImportApp.all.map(\.source)) == Set(HistoryFile.Source.allCases).subtracting([.csv, .pictures]))
        for app in ImportApp.all {
            #expect(app.steps.count == 3)
            #expect(app.openURL != nil)
            #expect(app.storeURL?.host() == "apps.apple.com")
        }
    }
}
