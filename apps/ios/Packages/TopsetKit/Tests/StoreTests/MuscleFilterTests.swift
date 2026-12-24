import Store
import Testing

@Suite("Muscle chips")
struct MuscleFilterTests {
    @Test("All lets every exercise through, no muscles included")
    func all() {
        #expect(MuscleFilter.all.includes(["cardio"]))
        #expect(MuscleFilter.all.includes([]))
    }

    @Test("a chip matches on primary muscles through their group")
    func groups() {
        #expect(MuscleFilter.chest.includes(["upper_chest"]))
        #expect(MuscleFilter.back.includes(["lats", "biceps"]))
        #expect(MuscleFilter.shoulders.includes(["rear_delts"]))
        #expect(MuscleFilter.arms.includes(["triceps"]))
        #expect(MuscleFilter.core.includes(["obliques"]))
        #expect(!MuscleFilter.chest.includes(["triceps"]))
    }

    @Test("Legs is quads, hamstrings, glutes and calves")
    func legs() {
        for muscle in ["quads", "hamstrings", "glutes", "adductors", "calves"] {
            #expect(MuscleFilter.legs.includes([muscle]))
        }
        #expect(!MuscleFilter.legs.includes(["lower_back"]))
    }

    @Test("an unknown muscle or cardio matches no chip but All")
    func unknown() {
        for filter in MuscleFilter.allCases where filter != .all {
            #expect(!filter.includes(["cardio", "made_up"]))
        }
    }

    @Test("each chip's catalog holds only its muscles, and All holds every lift and no cardio")
    func catalogs() {
        #expect(MuscleFilter.all.catalog == Catalog.lifts)
        #expect(!MuscleFilter.all.catalog.contains { $0.id == "treadmill-run" || $0.id == "spin-bike" })
        let chest = MuscleFilter.chest.catalog
        #expect(!chest.isEmpty)
        #expect(chest.allSatisfy { MuscleFilter.chest.includes($0.primaryMuscles) })
    }
}
