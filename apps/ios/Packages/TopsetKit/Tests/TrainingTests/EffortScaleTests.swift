import Testing

@testable import Training

@Suite("Effort: RPE or reps left")
struct EffortScaleTests {
    @Test("a lifter in their first year counts reps left; everyone else, and no profile, reads RPE")
    func scale() {
        #expect(EffortScale(.new) == .repsLeft)
        #expect(EffortScale(.intermediate) == .rpe)
        #expect(EffortScale(nil) == .rpe)
        #expect(EffortScaleSetting().scale == .rpe)
    }

    @Test("the same rating reads as RPE or as the reps left")
    func values() {
        #expect(EffortScale.rpe.value(8) == "8")
        #expect(EffortScale.repsLeft.value(8) == "2")
        #expect(EffortScale.repsLeft.value(6) == "4+")
        #expect(EffortScale.repsLeft.value(10) == "0")
        #expect(EffortScale.rpe.rated(8) == "RPE 8")
        #expect(EffortScale.repsLeft.rated(8) == "2 left")
        #expect(EffortScale.repsLeft.range(Bounds(min: 7, max: 8)) == "2–3 left")
        #expect(EffortScale.rpe.range(Bounds(min: 8, max: 8)) == "RPE 8")
    }

    @Test("after a set or a plan the effort joins on in the lifter's words")
    func after() {
        #expect("315 × 5" + EffortScale.rpe.after(8) == "315 × 5 @ 8")
        #expect("315 × 5" + EffortScale.repsLeft.after(8) == "315 × 5, 2 left")
        #expect("3 × 4–6" + EffortScale.rpe.after(Bounds(min: 7, max: 8)) == "3 × 4–6 @ 7–8")
        #expect("3 × 4–6" + EffortScale.repsLeft.after(6) == "3 × 4–6, 4+ left")
    }

    @Test("a row of sets lists each rating, with a dash for one not rated")
    func list() {
        #expect(EffortScale.rpe.list([8, nil, 9]) == "RPE 8, –, 9")
        #expect(EffortScale.repsLeft.list([8, nil, 9]) == "2, –, 1 left")
    }

    @Test("limits follow the scale")
    func limits() {
        #expect(EffortScale.rpe.atMost(8) == "RPE 8 or easier")
        #expect(EffortScale.repsLeft.atMost(8) == "2 or more left")
    }
}
