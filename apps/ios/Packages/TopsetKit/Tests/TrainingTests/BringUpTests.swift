import Testing

@testable import Training

@Suite("Bringing up a muscle")
struct BringUpTests {
    private static let muscles: [String: (main: [String], helpers: [String])] = [
        "bench": (["chest"], ["triceps", "front_delts"]), "row": (["upper_back", "lats"], ["biceps"]),
        "raise": (["side_delts"], []), "cable raise": (["side_delts"], []), "curl": (["biceps"], []),
        "squat": (["quads", "glutes"], []), "leg curl": (["hamstrings"], []), "pushdown": (["triceps"], []),
    ]

    private static func exercise(_ id: String) -> ExerciseInput? {
        muscles[id].map {
            ExerciseInput(
                id: id, primaryMuscles: $0.main, secondaryMuscles: $0.helpers, loadingType: .barbell,
                laterality: .bilateral, tracking: .weightReps)
        }
    }

    private static func day(_ key: String, _ lifts: [(String, Int)]) -> BringUp.Day {
        BringUp.Day(
            key: key,
            lifts: lifts.enumerated().map { .init(slotKey: "\(key).\($0)", exercise: $1.0, sets: $1.1) })
    }

    private static let week = [
        day("lower", [("squat", 5), ("leg curl", 4)]), day("upper-a", [("bench", 5), ("row", 5), ("raise", 3)]),
        day("lower-b", [("squat", 5), ("leg curl", 4)]), day("upper-b", [("bench", 5), ("row", 5), ("raise", 3)]),
    ]

    private func plan(
        _ muscles: [Muscle], age: Int? = 30, goal: Goal = .muscle,
        extra: [String] = ["cable raise"]
    ) -> [BringUp.Day] {
        BringUp.plan(
            Self.week, muscles: muscles,
            for: .init(
                experience: .intermediate, age: age, goal: goal, exercise: Self.exercise,
                liftsToAdd: { _ in extra }))
    }

    private func sets(_ day: BringUp.Day) -> Int { day.lifts.reduce(0) { $0 + $1.sets } }

    @Test("side delts gain sets and go first, chest and back give them up, legs stay as they are")
    func sideDelts() {
        let after = plan([.sideDelts])
        let gain = BringUp.sets(of: .sideDelts, in: after, exercise: Self.exercise) - 6
        #expect((2...6).contains(gain))
        #expect(after[1].lifts.first?.exercise == "raise" && after[3].lifts.first?.exercise == "raise")
        #expect(after[0] == Self.week[0] && after[2] == Self.week[2])
        #expect(after.map(sets) == Self.week.map(sets))
    }

    @Test("no muscle that holds drops under half its sets, or two thirds past 60", arguments: [30, 65])
    func holds(age: Int) {
        let before = BringUp.groups(in: Self.week, exercise: Self.exercise)
        let after = BringUp.groups(in: plan([.sideDelts, .biceps], age: age, extra: ["curl"]), exercise: Self.exercise)
        for (group, sets) in before where group != .shoulders && group != .arms {
            #expect((after[group] ?? 0) >= sets * (age >= 60 ? 2.0 / 3 : 0.5), "\(group)")
        }
    }

    @Test("a muscle with no lift of its own gets one on a day that trains the same half of the body")
    func newLift() {
        let after = plan([.biceps], extra: ["curl"])
        let days = after.filter { $0.lifts.contains { $0.exercise == "curl" } }
        #expect(days.count == 1 && days[0].key.hasPrefix("upper"))
        #expect(days[0].lifts.first { $0.exercise == "curl" }?.slotKey == nil)
    }

    @Test("a strength day still opens with its big lift")
    func strength() {
        #expect(plan([.sideDelts], goal: .strength)[1].lifts.map(\.exercise).prefix(2) == ["bench", "raise"])
    }

    @Test("a muscle with no lift to add leaves the week alone")
    func nothing() {
        #expect(plan([.calves], extra: []) == Self.week)
    }
}
