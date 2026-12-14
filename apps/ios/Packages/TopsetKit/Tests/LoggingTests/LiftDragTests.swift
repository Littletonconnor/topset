import Testing

@testable import Logging

@Suite("Lift drag")
struct LiftDragTests {
    @Test("a drag says which lift, and whether its superset moves with it")
    func parse() {
        #expect(LiftDrag.parse(LiftDrag.lift("sex_1"))?.id == "sex_1")
        #expect(LiftDrag.parse(LiftDrag.lift("sex_1"))?.wholeSuperset == false)
        #expect(LiftDrag.parse(LiftDrag.block("sex_2"))?.wholeSuperset == true)
        #expect(LiftDrag.parse("some text") == nil)
    }

    @Test("a set's drag carries its id, which no lift drag does")
    func setDrag() {
        #expect(LiftDrag.setID(LiftDrag.set("set_1")) == "set_1")
        #expect(LiftDrag.setID(LiftDrag.lift("sex_1")) == nil)
        #expect(LiftDrag.parse(LiftDrag.set("set_1")) == nil)
    }
}
