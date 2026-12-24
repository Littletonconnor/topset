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

    @Test("a lift never swaps for cardio, and cardio already in a day swaps only for cardio")
    func cardio() {
        #expect(SwapSheet.results("treadmill run", excluding: "back-squat").allSatisfy { $0.isLift })
        let machines = SwapSheet.results("rowing machine", excluding: "stationary-bike")
        #expect(machines.contains { $0.id == "rowing-machine" })
        #expect(!machines.contains { $0.isLift })
    }

    @Test("an empty search shows no results")
    func empty() {
        #expect(SwapSheet.results("", excluding: "barbell-bench-press").isEmpty)
    }
}
