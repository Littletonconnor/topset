import Testing
import Training

@testable import History

@Suite("Miles chart")
struct MilesChartTests {
    private func week(run: Double, walk: Double) throws -> RunWeek {
        let mile = RunUnit.mi.metres
        let outings = [(run, false), (walk, true)].filter { $0.0 > 0 }.map {
            RunWeek.Outing(localDate: "2026-12-22", metres: $0.0 * mile, seconds: nil, isWalk: $0.1)
        }
        return try #require(RunWeek.last(1, of: outings, through: "2026-12-22").first)
    }

    @Test("walks sit on top of runs with a sliver between, and only the top piece is rounded")
    func stacked() throws {
        let pieces = MilesChart.pieces([try week(run: 8, walk: 2)], unit: .mi)
        #expect(pieces.map(\.isWalk) == [false, true])
        #expect(pieces.map(\.isTop) == [false, true])
        #expect(pieces[1].from > pieces[0].to)
        #expect(abs(pieces[1].to - 10) < 0.001)
    }

    @Test("a week of one kind is one piece from zero, and an empty week draws nothing")
    func single() throws {
        let walk = MilesChart.pieces([try week(run: 0, walk: 2)], unit: .mi)
        #expect(walk.map(\.from) == [0])
        #expect(walk.map(\.isTop) == [true])
        #expect(MilesChart.pieces([try week(run: 0, walk: 0)], unit: .mi).isEmpty)
    }
}
