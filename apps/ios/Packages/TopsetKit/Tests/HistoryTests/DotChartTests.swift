import Foundation
import Testing

@testable import History

@MainActor
@Suite("Dot chart")
struct DotChartTests {
    @Test("dots shrink as the workouts add up, so they stay apart")
    func size() {
        #expect(DotChart.dotSize(2) > DotChart.dotSize(56))
        #expect(DotChart.dotSize(56) > DotChart.dotSize(400))
    }
}
