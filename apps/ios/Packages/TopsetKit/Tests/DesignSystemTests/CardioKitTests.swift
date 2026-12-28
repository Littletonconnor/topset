import Testing

@testable import DesignSystem

@MainActor
@Suite("What cardio is done on")
struct CardioKitTests {
    @Test("each kind shows what it is done on, and one with nothing of its own keeps the lifter")
    func kinds() {
        #expect(CardioKit.Kind(exerciseID: "walk") == .route)
        #expect(CardioKit.Kind(exerciseID: "outdoor-run") == .track)
        #expect(CardioKit.Kind(exerciseID: "spin-bike") == .wheel)
        #expect(CardioKit.Kind(exerciseID: "rowing-machine") == .boat)
        #expect(CardioKit.Kind(exerciseID: "swimming") == .pool)
        #expect(CardioKit.Kind(exerciseID: "stair-climber") == .stairs)
        #expect(CardioKit.Kind(exerciseID: "jump-rope") == nil)
    }
}
