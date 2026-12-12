import Store
import Testing

@testable import Logging

@Suite("Swap sheet")
struct SwapSheetTests {
    @Test("search finds other lifts and leaves out the one being swapped")
    func search() {
        let results = SwapSheet.results("bench", excluding: "barbell-bench-press")
        #expect(!results.isEmpty)
        #expect(!results.contains { $0.id == "barbell-bench-press" })
    }

    @Test("an empty search shows no results")
    func empty() {
        #expect(SwapSheet.results("", excluding: "barbell-bench-press").isEmpty)
    }
}
