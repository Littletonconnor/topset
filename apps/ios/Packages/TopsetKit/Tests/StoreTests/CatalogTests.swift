import Foundation
import Store
import Testing
import Training

@Suite("Catalog")
struct CatalogTests {
    @Test("all 1,752 exercises load from the bundled catalog")
    func loads() {
        #expect(Catalog.all.count == 1752)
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

    @Test("a search over the whole catalog stays inside one tap's budget for every keystroke")
    func searchBudget() throws {
        let limit = try Self.budget("exercise_search")
        _ = Catalog.search("warm")
        let typed = "incline dumbbell press"
        let clock = ContinuousClock()
        // Each keystroke's fastest of five typings, then the slowest keystroke: the shared runner pausing the
        // test or running other tests beside it only adds to a typing, and a slow keystroke is slow every time.
        let times = try (1...typed.count).map { length in
            let prefix = String(typed.prefix(length))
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
