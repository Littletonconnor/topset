import Testing

@testable import Logging

@Suite("Lift drag")
struct LiftDragTests {
    @Test("a set's drag carries its id, which a lift's drag never does")
    func setDrag() {
        #expect(LiftDrag.setID(LiftDrag.set("set_1")) == "set_1")
        #expect(LiftDrag.setID(LiftDrag.block("sex_1")) == nil)
        #expect(LiftDrag.setID("some text") == nil)
    }
}
