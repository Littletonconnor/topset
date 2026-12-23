import Testing
import Training

@testable import Contracts
@testable import Friends

@MainActor
@Suite("Your card as a friend sees it")
struct SharingPreviewTests {
    private let lift = FriendLiftRecord(
        exerciseID: "back-squat", topSet: .init(loadLb: 225, reps: 5, rpe: 8), newBest: true)

    private func line(days: Bool = false, workouts: Bool = true, strength: Bool = false, weights: Bool) -> String {
        SharingPreview.line(
            FriendSharingRecord(days: days, workouts: workouts, strength: strength, weights: weights), lift: lift,
            unit: .pounds)
    }

    @Test("a weight shows only while friends see weights")
    func weights() {
        #expect(line(weights: true) == "Back Squat 225 lb × 5")
        #expect(line(weights: false) == "Back Squat")
    }

    @Test("with workouts off nothing of them is left, whatever Weights says")
    func off() {
        #expect(line(days: true, workouts: false, weights: true) == "Workouts kept private")
        #expect(line(workouts: false, weights: true) == "Friends see only your name")
    }

    @Test("before the first shared workout an example stands in")
    func example() {
        #expect(SharingPreview.lift(.empty).exerciseID == "barbell-bench-press")
    }
}
