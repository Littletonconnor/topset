import Testing

@testable import AppFeature

@Suite("AppTab")
struct AppTabTests {
    @Test("four labelled tabs, in the order the design shows them")
    func order() {
        #expect(AppTab.allCases.map(\.title) == ["Home", "Programs", "History", "You"])
    }

    @Test("every tab has a symbol")
    func symbols() {
        #expect(AppTab.allCases.allSatisfy { !$0.symbol.isEmpty })
    }
}
