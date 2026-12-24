import Testing

@testable import Training

@Suite("Cardio kind")
struct CardioKindTests {
    @Test("catalog cardio maps to the matching kind")
    func kinds() {
        #expect(CardioKind(exerciseID: "treadmill-run", tracking: .distanceTime) == .running)
        #expect(CardioKind(exerciseID: "sprint", tracking: .distanceTime) == .running)
        #expect(CardioKind(exerciseID: "incline-treadmill-walk", tracking: .distanceTime) == .walking)
        #expect(CardioKind(exerciseID: "assault-bike", tracking: .distanceTime) == .cycling)
        #expect(CardioKind(exerciseID: "outdoor-cycling", tracking: .distanceTime) == .cycling)
        #expect(CardioKind(exerciseID: "rowing-machine", tracking: .distanceTime) == .rowing)
        #expect(CardioKind(exerciseID: "arc-trainer", tracking: .distanceTime) == .elliptical)
        #expect(CardioKind(exerciseID: "ski-erg", tracking: .distanceTime) == .skiing)
        #expect(CardioKind(exerciseID: "stair-climber", tracking: .time) == .stairs)
        #expect(CardioKind(exerciseID: "jump-rope", tracking: .time) == .jumpRope)
        #expect(CardioKind(exerciseID: "hiit-class", tracking: .time) == .intervals)
        #expect(CardioKind(exerciseID: "dance-class", tracking: .time) == .dance)
        #expect(CardioKind(exerciseID: "heavy-bag", tracking: .time) == .boxing)
        #expect(CardioKind(exerciseID: "mixed-cardio", tracking: .time) == .other)
        #expect(CardioKind(exerciseID: "custom-sled-thing", tracking: .distanceTime) == .other)
    }

    @Test("lifts, holds and carries aren't cardio")
    func notCardio() {
        #expect(CardioKind(exerciseID: "farmer-s-carry", tracking: .weightDistance) == nil)
        #expect(CardioKind(exerciseID: "plank", tracking: .time) == nil)
        #expect(CardioKind(exerciseID: "treadmill-run", tracking: .weightReps) == nil)
    }
}
