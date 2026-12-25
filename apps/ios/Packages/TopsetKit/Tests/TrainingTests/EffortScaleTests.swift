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

    @Test(
        "a reason worked out in RPE reads in reps left",
        arguments: [
            ("Hit 10, 10 at RPE 9.", "Hit 10, 10 with 1 left."),
            ("That was RPE 10.", "That was 0 left."),
            ("Hit 8, 8 at RPE 10. Same 135 until it's RPE 8.", "Hit 8, 8 with 0 left. Same 135 until it's 2 left."),
            (
                "Heavy weeks: 3–6 reps at RPE 8–9, to build strength.",
                "Heavy weeks: 3–6 reps with 1–2 left, to build strength."
            ),
            ("Hit 10 at RPE 7.5. Adding 10 lb.", "Hit 10 with 2 left. Adding 10 lb."),
            ("Held 45 s above RPE 8. Same next time.", "Held 45 s with under 2 left. Same next time."),
            ("Est. max 300. 225 should land your RPE.", "Est. max 300. 225 should leave the reps your plan asks for."),
            ("Stop at RPE 6.", "Stop with 4+ left."),
            ("Hit 10, 10. Adding 5 lb.", "Hit 10, 10. Adding 5 lb."),
        ])
    func reasons(reason: String, repsLeft: String) {
        #expect(EffortScale.repsLeft.reworded(reason) == repsLeft)
        #expect(EffortScale.rpe.reworded(reason) == reason)
    }
}
