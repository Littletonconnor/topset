import CoreGraphics
import Foundation
import Store
import Testing
import Training

@testable import History

@MainActor
@Suite("Where a lift's dots go in the sky")
struct SkyPlotTests {
    private let size = CGSize(width: 402, height: SkyPlot.height)

    private func day(_ offset: Int) -> Date { Date(timeIntervalSince1970: 1_790_000_000 + Double(offset) * 86_400) }

    /// A workout a day given, each with one set.
    private func lift(_ loads: [(Int, Double)], assisted: Bool = false) -> LiftDots {
        LiftDots(
            ExerciseHistory(
                loads.map {
                    (id: "d\($0.0)", date: day($0.0), sets: [SetInput(type: .working, loadLb: $0.1, reps: 8, rpe: 8)])
                },
                traits: ExerciseTraits(
                    tracking: assisted ? .assistedReps : .weightReps, loadingType: .barbell, laterality: .bilateral)),
            since: .distantPast)
    }

    private func points(_ lift: LiftDots) -> [CGPoint] {
        let plot = SkyPlot(lift, size: size)
        return lift.dots.map { plot.point($0, lift.measure) }
    }

    @Test("the first dot is on the left, the latest on the right, and heavier is higher")
    func climbs() throws {
        let points = points(lift([(0, 135), (7, 140), (14, 145)]))
        let (first, last) = (try #require(points.first), try #require(points.last))
        #expect(abs(first.x - SkyPlot.leading) < 0.01 && abs(last.x - (402 - SkyPlot.trailing)) < 0.01)
        #expect(abs(last.y - SkyPlot.top) < 0.01 && abs(first.y - (size.height - SkyPlot.bottom)) < 0.01)
    }

    @Test("one workout, and one weight held, are at the top")
    func flat() {
        #expect(points(lift([(0, 135)])).allSatisfy { abs($0.y - SkyPlot.top) < 0.01 && $0.x > 300 })
        #expect(points(lift([(0, 135), (7, 135), (14, 135)])).allSatisfy { abs($0.y - SkyPlot.top) < 0.01 })
    }

    @Test("less help is progress, so it climbs too")
    func help() throws {
        let assisted = lift([(0, 60), (7, 50), (14, 40)], assisted: true)
        #expect(assisted.measure == .help)
        let points = points(assisted)
        #expect(try #require(points.last).y < (try #require(points.first)).y)
    }

    @Test(
        "no dot is ever over the lifter, whichever way the weight went",
        arguments: [
            [(0, 135.0), (7, 140), (14, 145)], [(0, 200), (7, 190), (14, 150)],
            [(0, 135), (3, 200), (10, 200), (14, 135)],
            (0..<20).map { ($0, $0.isMultiple(of: 2) ? 100 : 200) },
        ])
    func clear(loads: [(Int, Double)]) {
        let lift = lift(loads)
        let plot = SkyPlot(lift, size: size)
        for point in lift.dots.map({ plot.point($0, lift.measure) }) {
            let isBeside = abs(point.x - plot.lifter) > SkyPlot.figure / 2
            #expect(isBeside || point.y < size.height - SkyPlot.figure)
        }
    }

    @Test("the lifter stands under the latest dot, and on the left when it came down")
    func side() {
        #expect(SkyPlot(lift([(0, 135), (7, 140), (14, 145)]), size: size).lifter == 300)
        #expect(SkyPlot(lift([(0, 200), (7, 190), (14, 150)]), size: size).lifter == 90)
    }

    @Test("dots shrink as the workouts add up, so they stay apart")
    func radius() {
        let sizes = [2, 20, 56, 400].map(SkyPlot.radius)
        #expect(sizes == sizes.sorted(by: >) && Set(sizes).count == 4)
    }
}
