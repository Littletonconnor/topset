import Store
import Testing
import Training

@Suite("Catalog: swaps")
struct CatalogSwapsTests {
    @Test("a lying leg curl swaps first for the seated curl: same muscle and movement, long length")
    func seatedFirst() {
        #expect(Catalog.alternatives(to: "lying-leg-curl").first?.id == "seated-leg-curl")
    }

    @Test("a home gym with dumbbells and a bench gets only lifts it can load")
    func homeGym() {
        let fit = SwapFit(equipment: ["bench", "dumbbell"])
        let found = Catalog.alternatives(to: "triceps-rope-pushdown", fit: fit)
        #expect(!found.isEmpty)
        #expect(found.allSatisfy { $0.equipment.allSatisfy { ["bench", "dumbbell", "bodyweight"].contains($0) } })
    }

    @Test("a shoulder limit leaves out overhead pressing")
    func shoulderLimit() {
        let fit = SwapFit(avoidPatterns: Swaps.avoidedPatterns([("Left shoulder", "No overhead pressing")]))
        let found = Catalog.alternatives(to: "dumbbell-lateral-raise", limit: 40, fit: fit)
        #expect(!found.contains { $0.movementPattern == "vertical_push" })
    }

    @Test("lifts the lifter has done rank above ones they haven't, other things equal")
    func loggedFirst() throws {
        // Every lift that fits, so one low in the order still has a place.
        let limit = Catalog.all.count
        let plain = Catalog.alternatives(to: "lying-leg-curl", limit: limit)
        let fit = SwapFit(logged: ["good-morning"])
        let ranked = Catalog.alternatives(to: "lying-leg-curl", limit: limit, fit: fit)
        let before = try #require(plain.firstIndex { $0.id == "good-morning" })
        let after = try #require(ranked.firstIndex { $0.id == "good-morning" })
        #expect(after < before)
    }
}
