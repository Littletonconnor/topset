import Testing
import Training

@testable import Contracts
@testable import Friends

@MainActor
@Suite("Your card as a friend sees it")
struct SharingPreviewTests {
    private let lift = FriendLiftRecord(
        exerciseID: "back-squat", topSet: .init(loadLb: 225, reps: 5, rpe: 8), newBest: true)

    private func line(days: Bool = false, strength: Bool = true, weights: Bool) -> String {
        SharingPreview.line(
            FriendSharingRecord(days: days, workouts: true, strength: strength, weights: weights), lift: lift,
            unit: .pounds)
    }

    @Test("the weight always comes with the lift")
    func weights() {
        #expect(line(weights: true) == "Back Squat 225 lb × 5")
        #expect(line(weights: false) == "Back Squat 225 lb × 5")
    }

    @Test("with strength off no lift is left")
    func off() {
        #expect(line(days: true, strength: false, weights: true) == "Lifts kept private")
        #expect(line(strength: false, weights: true) == "Friends see only your name")
    }

    @Test("turning Strength or Days on shares workouts again after an older app switched workouts off")
    func strengthBringsWorkouts() {
        var old = FriendSharingRecord(days: true, workouts: false, strength: false, weights: false)
        #expect(!FriendSharingScreen.switched(old, \.days, on: true).weights)
        #expect(FriendSharingScreen.switched(old, \.strength, on: true).workouts)
        #expect(FriendSharingScreen.switched(old, \.strength, on: true).weights)
        old.days = false
        #expect(FriendSharingScreen.switched(old, \.days, on: true).workouts)
    }

    @Test("before the first shared workout an example stands in")
    func example() {
        #expect(SharingPreview.lift(.empty).exerciseID == "barbell-bench-press")
    }
}
