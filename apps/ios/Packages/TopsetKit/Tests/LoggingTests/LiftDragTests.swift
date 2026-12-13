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
}
