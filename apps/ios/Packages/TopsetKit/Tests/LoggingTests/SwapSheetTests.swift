import Store
import Testing

@testable import Logging

@Suite("Swap sheet")
struct SwapSheetTests {
    @Test("search finds other lifts and leaves out the one being swapped")
    func search() {
        let results = SwapSheet.results("bench", excluding: "barbell-bench-press")
        #expect(!results.isEmpty)
        let ids = results.map(\.id)
        #expect(!ids.contains("barbell-bench-press"))
    }

    @Test("an empty search shows no results")
    func empty() {
        #expect(SwapSheet.results("", excluding: "barbell-bench-press").isEmpty)
    }
}
