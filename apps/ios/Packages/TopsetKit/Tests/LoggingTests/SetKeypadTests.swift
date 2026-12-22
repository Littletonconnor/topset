import CoreGraphics
import Testing
import Training

@testable import Logging

@Suite("Set keypad")
struct SetKeypadTests {
    @Test("a swipe that runs down at least 40 pt puts the keypad away")
    func swipeDownCloses() {
        #expect(SetKeypad.closes(CGSize(width: 0, height: 60)))
        #expect(SetKeypad.closes(CGSize(width: 20, height: 41)))
    }

    @Test("a short, upward or mostly sideways swipe leaves it open")
    func otherSwipesStay() {
        #expect(!SetKeypad.closes(CGSize(width: 0, height: 30)))
        #expect(!SetKeypad.closes(CGSize(width: 0, height: -80)))
        #expect(!SetKeypad.closes(CGSize(width: 90, height: 50)))
    }

    @Test("a barbell lift shows the plates for the weight being typed, and only then")
    func plateLine() {
        let gym = GymInput.standard
        let typing = SetKeypad.Plates(loading: .barbell, field: .weight, loadLb: 225, gym: gym)
        #expect(typing?.line == PlateMath.hint(loadLb: 225, gym: gym))
        #expect(typing?.line != nil)
        // The line keeps its place while reps are typed, so the keys don't move.
        #expect(SetKeypad.Plates(loading: .barbell, field: .reps, loadLb: 225, gym: gym)?.line == nil)
        #expect(SetKeypad.Plates(loading: .barbell, field: .reps, loadLb: 225, gym: gym) != nil)
        #expect(SetKeypad.Plates(loading: .dumbbell, field: .weight, loadLb: 50, gym: gym) == nil)
        #expect(SetKeypad.Plates(loading: nil, field: .weight, loadLb: 50, gym: gym) == nil)
    }

    @Test("the plan's RPE target rings its keys: one for 8, two for 7 to 8, none with no target")
    func targetKeys() {
        #expect(SetKeypad.isTarget(8, Bounds(min: 8, max: 8)))
        #expect(!SetKeypad.isTarget(9, Bounds(min: 8, max: 8)))
        #expect(SetKeypad.isTarget(7, Bounds(min: 7, max: 8)))
        #expect(SetKeypad.isTarget(8, Bounds(min: 7, max: 8)))
        #expect(!SetKeypad.isTarget(6, Bounds(min: 7, max: 8)))
        #expect(!SetKeypad.isTarget(8, nil))
    }
}

extension SetKeypadTests {
    @Test("the rest shows over the bar while typing, then says it is over")
    func restLine() {
        #expect(SetKeypad.restLine(92) == "Rest 1:32")
        #expect(SetKeypad.restLine(0) == "Rest over")
        #expect(SetKeypad.restLine(-5) == "Rest over")
    }
}
