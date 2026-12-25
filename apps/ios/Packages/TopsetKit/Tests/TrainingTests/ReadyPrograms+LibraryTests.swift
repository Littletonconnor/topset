import Testing

@testable import Training

extension ReadyProgramsTests {
    @Test("a home with one kind of weight gets the program written for it")
    func atHome() {
        let pick = { (gym: Set<String>, experience: Experience) in
            ready.pick(
                .muscle, days: 4, experience: experience, kit: GymGear.full(Array(gym), items: items))?.id
        }
        #expect(pick(["band"], .intermediate) == "just-bands")
        #expect(pick(["kettlebell"], .intermediate) == "just-kettlebells")
        #expect(pick(["pullup_bar"], .intermediate) == "no-weights")
        #expect(pick(["dumbbell", "bench"], .advanced) == "dumbbells-and-a-bench")
        #expect(pick(["barbell", "squat_rack", "bench"], .advanced) == "barbell-and-a-rack")
        #expect(pick(["barbell", "squat_rack", "bench", "dumbbell"], .advanced) == "muscle-all-over")
        #expect(pick(Self.everything, .intermediate) == "muscle-all-over")
        #expect(pick(["band"], .new) == ReadyPrograms.first)
    }

    @Test("every shelf has at least three programs")
    func shelves() {
        for shelf in ReadyPrograms.Shelf.allCases {
            #expect(ready.programs.count { $0.shelf == shelf } >= 3, "\(shelf)")
        }
    }

    @Test("a program for one area gives it more sets than Muscle All Over does")
    func oneArea() throws {
        let all = try #require(ready.program("muscle-all-over")).version(days: 4).days
        let areas: [String: Muscle] = [
            "chest-first": .chest, "back-first": .lats, "shoulders-first": .sideDelts, "arms-first": .biceps,
            "quads-first": .quads, "glutes-and-legs-first": .glutes,
        ]
        let who = lifter(Self.everything, new: false)
        for (id, muscle) in areas {
            let days = try #require(ready.program(id)).version(days: 4).days
            let sets = { (week: [ReadyPrograms.Day]) in
                week.flatMap(\.lifts).reduce(0) { $0 + who.credit(muscle, from: $1) * Double($1.sets) }
            }
            #expect(sets(days) >= sets(all) + 3, "\(id): \(sets(days)) against \(sets(all))")
        }
    }
}
