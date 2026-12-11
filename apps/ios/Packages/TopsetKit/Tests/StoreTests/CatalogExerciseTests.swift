import Store
import Testing

@Suite("Catalog exercise")
struct CatalogExerciseTests {
    @Test("the detail line names the muscle and the equipment")
    func detail() throws {
        let bench = try #require(Catalog.exercise("barbell-bench-press"))
        #expect(bench.detail == "Chest · Barbell")
    }
}
