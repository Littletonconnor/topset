import Testing

@testable import Training

@Suite("Run review")
struct RunReviewTests {
    let mile = RunUnit.mi.metres

    func run(_ date: String, miles: Double, minutes: Double, splits: [Double] = []) -> RunInput {
        RunInput(
            localDate: date, metres: miles * mile, seconds: minutes * 60,
            splits: splits.map { RunSplit(metres: mile, seconds: $0) })
    }

    @Test("compares mile time, distance and heart rate with the last 4 runs")
    func changes() {
        let earlier = [
            (run(run: "2026-12-01", 3, 27), 150), (run(run: "2026-12-05", 3, 27), 155),
            (run(run: "2026-12-08", 2, 18), 160), (run(run: "2026-12-10", 2, 18), 155),
            (run(run: "2026-11-01", 10, 200), 120),
        ].map { (run: $0.0, bpm: Optional($0.1)) }
        let review = RunReview(run: run("2026-12-12", miles: 3, minutes: 25.5), bpm: 150, earlier: earlier, unit: .mi)
        #expect(review.changes.map(\.kind) == [.pace, .distance, .heartRate])
        #expect(review.changes.map { ($0.change * 10).rounded() / 10 } == [30, (0.5 * mile * 10).rounded() / 10, 5])
        #expect(review.changes.allSatisfy { $0.better })
    }

    @Test("stands alone with fewer than 2 earlier runs")
    func alone() {
        let review = RunReview(
            run: run("2026-12-12", miles: 3, minutes: 27), bpm: nil,
            earlier: [(run: run("2026-12-01", miles: 3, minutes: 27), bpm: nil)], unit: .mi)
        #expect(review.changes.isEmpty)
    }

    @Test("names the records this run set, fastest mile first")
    func bests() {
        let earlier = [run("2026-12-01", miles: 3, minutes: 27, splits: [540, 540, 540])]
        let review = RunReview(
            run: run("2026-12-12", miles: 3.5, minutes: 30, splits: [520, 510, 500]), bpm: nil,
            earlier: earlier.map { (run: $0, bpm: nil) }, unit: .mi)
        #expect(review.bests.first == .fastestSplit(seconds: 500, by: 40))
        #expect(review.bests.contains(.longest(metres: 3.5 * mile)))
    }

    @Test("says how long since a run this long")
    func longestSince() {
        let earlier = [
            run("2026-10-04", miles: 4, minutes: 40), run("2026-12-01", miles: 2, minutes: 20),
            run("2026-12-05", miles: 2, minutes: 20),
        ].map { (run: $0, bpm: Int?.none) }
        let review = RunReview(run: run("2026-12-12", miles: 3.5, minutes: 33), bpm: nil, earlier: earlier, unit: .mi)
        #expect(review.longestSince == "2026-10-04")
    }
}

extension RunReviewTests {
    func run(run date: String, _ miles: Double, _ minutes: Double) -> RunInput {
        run(date, miles: miles, minutes: minutes)
    }
}
