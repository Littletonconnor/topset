import Store
import Testing

@Suite("Catalog")
struct CatalogTests {
    @Test("all 332 exercises load from the bundled catalog")
    func loads() {
        #expect(Catalog.all.count == 332)
        #expect(Catalog.exercise("barbell-bench-press")?.name == "Barbell Bench Press")
    }

    @Test("a search puts names that start with the query first")
    func search() {
        let results = Catalog.search("bench")
        #expect(results.first?.id == "barbell-bench-press")
    }

    @Test("an alias finds its exercise")
    func alias() {
        #expect(Catalog.search("rdl").contains { $0.id.contains("romanian-deadlift") })
    }
}
