import Foundation
import Store
import Testing
import Training

@testable import History

@MainActor
@Suite("The dates under a lift's dots")
struct SkyDatesTests {
    /// Friday, Jan 15, 2027.
    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    private func dates(_ daysAgo: [Int]) -> SkyDates {
        let history = ExerciseHistory(
            daysAgo.map {
                (
                    id: "d\($0)", date: now.addingTimeInterval(-Double($0) * 86_400),
                    sets: [SetInput(type: .working, loadLb: 200, reps: 5, rpe: 8)]
                )
            }, traits: ExerciseTraits(tracking: .weightReps, loadingType: .barbell, laterality: .bilateral))
        return SkyDates(LiftDots(history, since: .distantPast, now: now), now: now)
    }

    @Test("few workouts have their first and last day, and one has only its own")
    func few() {
        func label(_ daysAgo: Double) -> String {
            now.addingTimeInterval(-daysAgo * 86_400).formatted(.dateTime.month(.abbreviated).day())
        }
        let few = dates([10, 5, 0])
        #expect(few.first == label(10) && few.last == label(0) && few.months.isEmpty)
        #expect(dates([0]).first == nil && dates([0]).last == label(0))
    }

    @Test("a year of them has months, and more than a year has their years")
    func months() {
        let year = dates((0..<50).reversed().map { $0 * 7 })
        #expect(year.first == nil && (2...ChartTicks.most).contains(year.months.count))
        #expect(year.months.allSatisfy { $0.label.count == 3 })
        #expect(dates((0..<50).reversed().map { $0 * 14 }).months.allSatisfy { $0.label.contains("202") })
    }
}
