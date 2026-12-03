@testable import AppFeature
import Home
import Testing

@Suite("AppTab")
struct AppTabTests {
    @Test("four labelled tabs, in the order the design shows them")
    func order() {
        #expect(AppTab.allCases.map(\.title) == ["Home", "Programs", "History", "You"])
    }

    @Test("Home's set-up route opens the Programs tab")
    func homeRoute() {
        #expect(AppTab(HomeRoute.programs) == .programs)
    }
}
