import Foundation
import Store
import Testing

@testable import History

@MainActor
@Suite("Trend chart")
struct TrendChartTests {
    func day(_ offset: Int) -> Date { Date(timeIntervalSince1970: 1_790_000_000 + Double(offset) * 86_400) }
    func point(_ offset: Int, _ value: Double) -> TrendChart.Point {
        TrendChart.Point(id: "\(offset)", date: day(offset), value: value)
    }

    @Test("touching picks the closest session")
    func nearest() {
        let points = [point(0, 100), point(7, 105), point(14, 110)]
        #expect(TrendChart.nearest(day(2), in: points)?.id == "0")
        #expect(TrendChart.nearest(day(5), in: points)?.id == "7")
        #expect(TrendChart.nearest(day(30), in: points)?.id == "14")
    }

    @Test("time off breaks the line into runs")
    func runs() {
        let points = [point(0, 100), point(7, 105), point(40, 102)]
        let gaps = ExerciseHistory.gaps(points.map(\.date))
        #expect(TrendChart.runs(points, gaps: gaps) == ["0": 0, "7": 0, "40": 1])
    }

    @Test("the line never touches the card's edges")
    func domain() {
        let range = TrendChart.domain([point(0, 100), point(7, 120)])
        #expect(range.lowerBound < 100)
        #expect(range.upperBound > 120)
    }
}
