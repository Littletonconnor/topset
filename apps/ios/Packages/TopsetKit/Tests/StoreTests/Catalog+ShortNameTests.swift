import Testing

@testable import Store

@Suite("A lift's short name")
struct CatalogShortNameTests {
    @Test("the big lifts in a word, and the rest without what they are done with")
    func short() {
        #expect(Catalog.shortName("back-squat") == "Squat")
        #expect(Catalog.shortName("romanian-deadlift") == "RDL")
        #expect(Catalog.shortName("barbell-row") == "Row")
        #expect(Catalog.shortName("leg-press") == "Leg Press")
    }

    @Test(
        "a long name keeps its end, whole words only",
        arguments: [
            ("Underhand Seated Cable Row", "Cable Row"), ("Hip Abduction Machine", "Hip Abduction"),
            ("Machine Preacher Curl", "Preacher Curl"), ("Smith Machine Squat", "Smith Squat"),
            ("Incline Bench Press", "Incline Bench"), ("Barbell Clean and Jerk", "Clean and Jerk"),
            ("Dumbbell Curl", "Curl"), ("Face Pull with External Rotation", "Face Pull"), ("Cable", "Cable"),
            ("Machine", "Machine"),
        ])
    func long(name: String, short: String) {
        #expect(Catalog.short(name) == short)
    }

    @Test("under a pin a name keeps to one line, and one too long is the lift alone")
    func oneLine() {
        #expect(Catalog.oneLine("Preacher Curl") == "Preacher Curl")
        #expect(Catalog.oneLine("Reverse-Grip Pulldown") == "Pulldown")
        #expect(Catalog.oneLineName("back-squat") == "Squat")
        #expect(
            Catalog.all.allSatisfy {
                !Catalog.oneLineName($0.id).contains(" ") || Catalog.oneLineName($0.id).count <= 14
            })
    }

    @Test("every lift in the catalog has one, at most two words and what joins them")
    func all() {
        for exercise in Catalog.all {
            let words = Catalog.shortName(exercise.id).split(separator: " ")
            #expect((1...5).contains(words.count), "\(exercise.name)")
        }
    }
}
