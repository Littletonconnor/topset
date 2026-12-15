import Testing

@testable import Programs

@Suite("Muscle chips")
struct MuscleFilterTests {
    @Test("All lets every exercise through, cardio and no muscles included")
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
}
