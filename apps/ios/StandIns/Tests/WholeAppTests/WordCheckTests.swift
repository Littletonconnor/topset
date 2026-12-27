import Testing
import Training

@Suite("Word check")
struct WordCheckTests {
    @Test(
        "finds what a lifter should never read",
        arguments: [
            "1 workouts", "Down 1 reps", "Optional(3)", "185 kg", "104.32624 lb", "8-10 reps", "%lld sets", "0 lb",
        ])
    func wrong(_ text: String) {
        #expect(WordCheck.problems(in: text, unit: .pounds).count == 1)
    }

    @Test(
        "leaves good text alone",
        arguments: [
            "1 workout", "0.1 miles", "11 sets", "Set 1 sets your loads", "8–10 reps", "185 lb", "Dec 3, 2026",
            "2026-12-27", "1 press", "0 of 1 sets", "Finance", "Up 102.25 lb", "100 lb", "2.0 lb",
        ])
    func right(_ text: String) {
        #expect(WordCheck.problems(in: text, unit: .pounds).isEmpty)
    }

    @Test("reads a kilogram lifter's text in kilograms")
    func kilograms() {
        #expect(WordCheck.problems(in: "100 kg", unit: .kilograms).isEmpty)
        #expect(WordCheck.problems(in: "225 lb", unit: .kilograms).count == 1)
    }
}
