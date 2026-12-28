import Testing

@testable import DesignSystem

@MainActor
@Suite("A flip board's numbers")
struct FlipCardTests {
    @Test("a card falls through a few numbers and always ends on the new one")
    func steps() {
        #expect(FlipSteps.between("0", "64") == ["0", "21", "43", "64"])
        #expect(FlipSteps.between("10", "12") == ["10", "11", "12"])
        #expect(FlipSteps.between("64", "64") == ["64"])
        #expect(FlipSteps.between("12", "9").last == "9")
    }

    @Test("a mile's time falls through times, and a first go from the dash in one turn")
    func times() {
        #expect(FlipSteps.between("8:14", "7:58") == ["8:14", "8:09", "8:03", "7:58"])
        #expect(FlipSteps.between("–", "7:58") == ["–", "7:58"])
        #expect(FlipSteps.between("59:59", "1:02:03") == ["59:59", "1:02:03"])
    }
}
