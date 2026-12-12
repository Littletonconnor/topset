import Testing

@testable import Store

@Suite("Name score")
struct NameScoreTests {
    static let scorer = NameScore(names: [
        "Barbell Bench Press", "Dumbbell Bench Press", "Incline Dumbbell Bench Press", "Back Squat", "Hack Squat",
        "Romanian Deadlift", "Deadlift",
    ])

    @Test("Jaro-Winkler matches the published examples")
    func jaroWinkler() {
        #expect(abs(NameScore.jaroWinkler("martha", "marhta") - 0.961) < 0.001)
        #expect(abs(NameScore.jaroWinkler("dwayne", "duane") - 0.84) < 0.001)
        #expect(NameScore.jaroWinkler("press", "press") == 1)
        #expect(NameScore.jaroWinkler("abc", "xyz") == 0)
    }

    @Test("abbreviations expand, filler words drop, plurals trim")
    func words() {
        #expect(NameScore.words("DB Incline Press (Dumbbells)") == ["dumbbell", "incline", "press", "dumbbell"])
        #expect(NameScore.words("RDL") == ["romanian", "deadlift"])
        #expect(NameScore.words("Squat with the Bands") == ["squat", "band"])
    }

    @Test("the same words score 1; a name with other equipment never reaches Sure")
    func scores() {
        #expect(Self.scorer.score("Bench Press Barbell", "Barbell Bench Press") == 1)
        #expect(Self.scorer.score("Dumbbell Bench Press", "Barbell Bench Press") <= NameScore.equipmentCap)
        #expect(Self.scorer.score("RDL", "Romanian Deadlift") == 1)
    }

    @Test("an exercise's equipment covers a name that says it")
    func gear() {
        let words = NameScore.words("Barbell Back Squat")
        let plain = Self.scorer.score(words, NameScore.words("Back Squat"))
        let gear = NameScore.gear(["barbell", "squat_rack"])
        let geared = Self.scorer.score(words, NameScore.words("Back Squat"), gear: gear)
        #expect(plain < NameScore.sure)
        #expect(geared == 1)
        let machines = NameScore.gear(["smith_machine", "plate_loaded_machine", "bench"])
        #expect(machines == ["smith", "machine", "plate", "machine"])
    }

    @Test("a rare word that differs outweighs a common one that matches")
    func rareWords() {
        #expect(Self.scorer.score("Hack Squat", "Back Squat") < NameScore.possible)
    }
}
