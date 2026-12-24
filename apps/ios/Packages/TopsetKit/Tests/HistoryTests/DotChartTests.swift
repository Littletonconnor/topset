import Foundation
import Testing

@testable import History

@MainActor
@Suite("Dot chart")
struct DotChartTests {
    @Test("the dates span both lifters' dots")
    func range() {
        let early = Date(timeIntervalSince1970: 1_790_000_000)
        let late = early.addingTimeInterval(86_400)
        let points = [late, early].map { TrendChart.Point(id: "\($0)", date: $0, value: 1) }
        #expect(DotChart.range(points) == early...late)
    }

    @Test("dots shrink as the workouts add up, so they stay apart")
    func size() {
        #expect(DotChart.dotSize(2) > DotChart.dotSize(56))
        #expect(DotChart.dotSize(56) > DotChart.dotSize(400))
    }
}
