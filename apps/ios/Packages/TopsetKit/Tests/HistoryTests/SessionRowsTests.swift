import Foundation
import Store
import Testing
import Training

@testable import History

@MainActor
@Suite("A lift's workouts as rows")
struct SessionRowsTests {
    private let now = Date.now

    private func rows(_ workouts: [(ago: Int, load: Double, reps: Int)]) -> [SessionRows.Row] {
        SessionRows.rows(
            ExerciseHistory(
                workouts.map {
                    (
                        id: "\($0.ago)", date: now.addingTimeInterval(-Double($0.ago) * 86_400),
                        sets: [SetInput(type: .working, loadLb: $0.load, reps: $0.reps, rpe: 8)]
                    )
                }, traits: ExerciseTraits(tracking: .weightReps, loadingType: .barbell, laterality: .bilateral)),
            exerciseID: "back-squat")
    }

    @Test("a new best beats the six months before it, and the first is never one")
    func bests() {
        let rows = rows([(300, 250, 5), (21, 200, 5), (14, 205, 5), (7, 205, 5), (0, 195, 5)])
        #expect(rows.map(\.isBest) == [false, false, true, false, false], "newest first")
        #expect(rows.map(\.change?.text) == ["−10 lb", "Same", "+5 lb", "−50 lb", "First"])
        #expect(rows.first?.value == 195)
    }

    @Test("the day and how hard it was share a line")
    func detail() throws {
        let rows = rows([(7, 200, 5), (0, 205, 5)])
        #expect(SessionRows.detail(rows[0], now: now) == "Today · RPE 8")
        #expect(SessionRows.detail(rows[1], now: now).hasSuffix(" · RPE 8"))
    }
}
