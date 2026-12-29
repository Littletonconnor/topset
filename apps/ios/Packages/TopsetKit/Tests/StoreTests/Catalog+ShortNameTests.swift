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
}
