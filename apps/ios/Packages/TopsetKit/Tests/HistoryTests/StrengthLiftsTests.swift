import Testing

@testable import History

@Suite("Strength lifts")
struct StrengthLiftsTests {
    @Test("with nothing saved, bench press, squat and deadlift come first, then the most recent")
    func defaults() {
        let available = ["romanian-deadlift", "deadlift", "barbell-row", "barbell-bench-press"]
        #expect(
            StrengthLifts.shown(saved: "", available: available) == [
                "barbell-bench-press", "deadlift", "romanian-deadlift",
            ])
        #expect(StrengthLifts.shown(saved: "", available: ["barbell-row"]) == ["barbell-row"])
        #expect(StrengthLifts.shown(saved: "", available: []).isEmpty)
    }

    @Test("the lifter's pick keeps its order, drops lifts with no est. max, and holds five at most")
    func saved() {
        let available = ["a", "b", "c", "d", "e", "f"]
        #expect(StrengthLifts.shown(saved: "c,gone,a", available: available) == ["c", "a"])
        #expect(StrengthLifts.shown(saved: "f,e,d,c,b,a", available: available) == ["f", "e", "d", "c", "b"])
        #expect(StrengthLifts.shown(saved: "gone", available: ["deadlift"]) == ["deadlift"])
    }

    @Test("a pick round-trips through its stored text")
    func storage() {
        #expect(StrengthLifts.decode(StrengthLifts.encode(["deadlift", "back-squat"])) == ["deadlift", "back-squat"])
        #expect(StrengthLifts.decode("").isEmpty)
    }

    @Test("toggling adds at the end, keeps at least one and at most five")
    func toggle() {
        #expect(StrengthLifts.toggle("b", in: ["a"]) == ["a", "b"])
        #expect(StrengthLifts.toggle("a", in: ["a", "b"]) == ["b"])
        #expect(StrengthLifts.toggle("a", in: ["a"]) == ["a"])
        let full = ["a", "b", "c", "d", "e"]
        #expect(StrengthLifts.toggle("f", in: full) == full)
        #expect(!StrengthLifts.canToggle("f", in: full))
    }
}
