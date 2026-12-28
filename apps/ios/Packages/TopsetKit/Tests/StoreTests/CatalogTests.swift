import Foundation
import Store
import Testing
import Training

@Suite("Catalog")
struct CatalogTests {
    @Test("all 1,807 exercises load from the bundled catalog")
    func loads() {
        #expect(Catalog.all.count == 1807)
        #expect(Catalog.exercise("barbell-bench-press")?.name == "Barbell Bench Press")
    }

    @Test("an exercise reads out its main muscles and the ones that help")
    func muscles() throws {
        let hinge = try #require(Catalog.exercise("romanian-deadlift"))
        #expect(hinge.muscles == "Hamstrings, glutes")
        #expect(hinge.helperMuscles == "Lower back, forearms")
        #expect(Catalog.all.allSatisfy { !$0.muscles.isEmpty })
    }

    @Test("a search puts an exact name or alias first")
    func search() {
        #expect(Catalog.search("bench").first?.id == "barbell-bench-press")
        #expect(Catalog.search("ohp").first?.id == "overhead-press")
        #expect(Catalog.search("Muscle-Up").first?.id == "muscle-up")
    }

    @Test("an alias finds its exercise")
    func alias() {
        #expect(Catalog.search("rdl").contains { $0.id.contains("romanian-deadlift") })
        #expect(Catalog.search("trx push").first?.id == "suspension-push-up")
    }

    @Test("the lifts hold no cardio, and a search for cardio among them says so")
    func cardioApart() {
        #expect(Catalog.lifts.allSatisfy { !CardioExercises.isCardio($0.id) })
        #expect(Catalog.lifts.contains { $0.id == "farmer-s-carry" })
        #expect(Catalog.search("spin bike", in: Catalog.lifts).isEmpty)
        #expect(Catalog.namesCardio("spin bike"))
        #expect(!Catalog.namesCardio("bench"))
        #expect(!Catalog.namesCardio(""))
    }

    @Test("hyphens, spaces and apostrophes don't matter")
    func punctuation() {
        #expect(Catalog.search("pull up").first?.id == "pull-up")
        #expect(Catalog.search("farmers carry").first?.id == "farmer-s-carry")
        #expect(Catalog.search("t bar").prefix(3).contains { $0.id == "t-bar-row" })
    }

    @Test("an accented name matches whether the accent is typed as one character or two")
    func accents() {
        let crepe = CatalogExercise(
            id: "custom-crepe-curl", name: "Cr\u{E9}pe Curl", aliases: [], equipment: ["dumbbell"],
            loadingType: .dumbbell, mechanic: .isolation, laterality: .bilateral, tracking: .weightReps)
        #expect(Catalog.search("cr\u{E9}pe", in: [crepe]).map(\.id) == ["custom-crepe-curl"])
        #expect(Catalog.search("cre\u{301}", in: [crepe]).map(\.id) == ["custom-crepe-curl"])
        #expect(Catalog.search("cre", in: [crepe]).isEmpty)
    }

    @Test("names whose words start with the query come before aliases that do")
    func tiers() {
        #expect(Catalog.search("lat raise").first?.id == "dumbbell-lateral-raise")
        #expect(Catalog.search("incline db").first?.id == "incline-dumbbell-bench-press")
    }

    @Test(
        "another app's name for a lift finds it first",
        arguments: [
            ("Romanian Deadlift (Barbell)", "romanian-deadlift"),
            ("Overhead Press (Barbell)", "overhead-press"),
            ("Leg Press (Machine)", "leg-press"),
            ("dumbbell bicep curl", "dumbbell-curl"),
            ("barbell military press", "overhead-press"),
            ("triceps pressdown", "triceps-rope-pushdown"),
            ("one hand lat pulldown", "single-arm-lat-pulldown"),
            ("reverse plank", "reverse-plank"),
        ])
    func otherWordings(name: String, id: String) {
        #expect(Catalog.search(name).first?.id == id)
        #expect(Catalog.search(name, in: Catalog.lifts).first?.id == id)
    }

    @Test("a longer name Topset doesn't know gives the closest lift")
    func closest() {
        #expect(Catalog.search("Dumbbell Drag Pause Curl").first?.id == "dumbbell-drag-curl")
        #expect(Catalog.search("Kettlebell Racked Reverse Lunge").first?.id == "kettlebell-reverse-lunge")
        #expect(Catalog.search("zottman zebra").isEmpty)
    }

    @Test("a lift this list leaves out is not answered with another")
    func leftOut() {
        let known = Catalog.search("single leg press machine")
        #expect(known.first?.id == "single-leg-leg-press")
        let others = Catalog.lifts.filter { lift in !known.contains { $0.id == lift.id } }
        #expect(Catalog.search("single leg press machine", in: others).isEmpty)
    }

    @Test("a search over the whole catalog stays inside one tap's budget for every keystroke")
    func searchBudget() throws {
        let limit = try Self.budget("exercise_search")
        _ = Catalog.search("warm")
        // The second one finds nothing in full at its end, so its last keystrokes look for the closest lifts too.
        let typed = ["incline dumbbell press", "dumbbell drag pause curl"]
        let clock = ContinuousClock()
        // Each keystroke's fastest of five typings, then the slowest keystroke: the shared runner pausing the
        // test or running other tests beside it only adds to a typing, and a slow keystroke is slow every time.
        let keystrokes = typed.flatMap { name in (1...name.count).map { String(name.prefix($0)) } }
        let times = try keystrokes.map { prefix in
            return try #require((0..<5).map { _ in clock.measure { _ = Catalog.search(prefix) } }.min())
        }
        let fastestEach = try #require(times.max())
        #expect(fastestEach < .milliseconds(limit), "exercise_search took \(fastestEach), budget \(limit) ms")
    }

    @Test("a search of the equipment list stays inside the same budget")
    func equipmentSearchBudget() throws {
        let limit = try Self.budget("exercise_search")
        _ = EquipmentList.search("warm")
        let clock = ContinuousClock()
        let fastest = try #require(
            (0..<5).map { _ in clock.measure { _ = EquipmentList.search("press machine") } }.min())
        #expect(fastest < .milliseconds(limit), "the equipment search took \(fastest), budget \(limit) ms")
    }

    /// A budget's limit in milliseconds from perf-budgets.json at the repo root.
    private static func budget(_ id: String, file: String = #filePath) throws -> Int {
        var root = URL(filePath: file)
        // Tests/StoreTests/CatalogTests.swift is seven levels below the root.
        for _ in 0..<7 { root.deleteLastPathComponent() }
        let data = try Data(contentsOf: root.appending(path: "perf-budgets.json"))
        let object = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        let budgets = object?["budgets"] as? [[String: Any]] ?? []
        let limit = budgets.first { $0["id"] as? String == id }?["limit"] as? Int
        return try #require(limit)
    }
}
