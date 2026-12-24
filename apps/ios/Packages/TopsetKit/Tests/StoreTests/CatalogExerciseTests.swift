import Store
import Testing
import Training

@Suite("Catalog exercise")
struct CatalogExerciseTests {
    @Test("the detail line names the muscle and the equipment")
    func detail() throws {
        let bench = try #require(Catalog.exercise("barbell-bench-press"))
        #expect(bench.detail == "Chest · Barbell")
        #expect(try #require(Catalog.exercise("rowing-machine")).detail == "")
        #expect(try #require(Catalog.exercise("plank")).detail == "Abs · Bodyweight")
    }

    @Test("holds, carries, cardio and assisted lifts name their type; lifts don't")
    func typeLabel() throws {
        #expect(try #require(Catalog.exercise("plank")).typeLabel == "Hold")
        #expect(try #require(Catalog.exercise("farmer-s-carry")).typeLabel == "Carry")
        #expect(try #require(Catalog.exercise("rowing-machine")).typeLabel == "Cardio")
        #expect(try #require(Catalog.exercise("sprint")).typeLabel == "Distance and time")
        #expect(try #require(Catalog.exercise("barbell-bench-press")).typeLabel == nil)
    }

    @Test("only a straight bar's weight is known, so only its plates can be worked out")
    func straightBar() throws {
        #expect(try #require(Catalog.exercise("barbell-bench-press")).usesStraightBar)
        for id in ["ez-bar-curl", "trap-bar-deadlift", "landmine-press", "dumbbell-bench-press"] {
            #expect(try !#require(Catalog.exercise(id)).usesStraightBar)
        }
    }

    @Test("a carry reads in yards, a rower in metres")
    func distanceScale() throws {
        #expect(try #require(Catalog.exercise("farmer-s-carry")).distanceUnit == .short)
        #expect(try #require(Catalog.exercise("rowing-machine")).distanceUnit == .metres)
        #expect(try #require(Catalog.exercise("barbell-bench-press")).distanceUnit == nil)
    }
}
