import Foundation
import Testing

@testable import History

@MainActor
@Suite("Dot chart")
struct DotChartTests {
    @Test("the scales fit both lifters, or the one there is")
    func union() {
        #expect(DotChart.union(1...3, 2...5) == 1...5)
        #expect(DotChart.union(1...3, nil) == 1...3)
        #expect(DotChart.union(Int?.none.map { $0...$0 }, nil) == nil)
    }

    @Test("dots shrink as the workouts add up, so they stay apart")
    func size() {
        #expect(DotChart.dotSize(2) > DotChart.dotSize(56))
        #expect(DotChart.dotSize(56) > DotChart.dotSize(400))
    }
}
