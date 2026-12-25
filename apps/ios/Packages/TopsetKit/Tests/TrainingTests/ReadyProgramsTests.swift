import Foundation
import Testing

@testable import Training

private struct CatalogRow: Decodable {
    let id: String
    let primaryMuscles: [String]
    let secondaryMuscles: [String]
    let equipment: [String]
    let movementPattern: String
    let mechanic: String

    enum CodingKeys: String, CodingKey {
        case id, equipment, mechanic
        case primaryMuscles = "primary_muscles"
        case secondaryMuscles = "secondary_muscles"
        case movementPattern = "movement_pattern"
    }
}

private struct CatalogFile: Decodable {
    let exercises: [CatalogRow]
}

private struct EquipmentFile: Decodable {
    let sections: [Section]

    struct Section: Decodable {
        let items: [GymGear.Item]
    }
}

@Suite("Ready-made programs")
struct ReadyProgramsTests {
    static func read<File: Decodable>(_ name: String) throws -> File {
        var url = URL(filePath: #filePath).resolvingSymlinksInPath()
        for _ in 0..<7 { url = url.deletingLastPathComponent() }
        let file = url.appending(path: "packages/catalog/\(name).json")
        return try JSONDecoder().decode(File.self, from: Data(contentsOf: file))
    }

    let ready: ReadyPrograms
    private let rows: [String: CatalogRow]
    let items: [GymGear.Item]

    init() throws {
        ready = try Self.read("programs")
        let file: CatalogFile = try Self.read("exercises")
        rows = Dictionary(uniqueKeysWithValues: file.exercises.map { ($0.id, $0) })
        let equipment: EquipmentFile = try Self.read("equipment")
        items = equipment.sections.flatMap(\.items)
    }

    static let everything: Set<String> = [
        "barbell", "squat_rack", "bench", "dumbbell", "cable", "machine", "pullup_bar", "smith_machine",
    ]
    /// Gyms with something to pull on, since back work needs it.
    static let gyms: [String: Set<String>] = [
        "full": everything,
        "no barbell": everything.subtracting(["barbell", "squat_rack"]),
        "home rack": ["barbell", "squat_rack", "bench", "dumbbell", "pullup_bar"],
        "barbell only": ["barbell", "squat_rack", "bench"],
        "dumbbells and a bench": ["dumbbell", "bench"],
        "dumbbells": ["dumbbell"],
    ]

    func exercise(_ id: String) -> ExerciseInput? {
        rows[id].map {
            ExerciseInput(
                id: $0.id, primaryMuscles: $0.primaryMuscles, secondaryMuscles: $0.secondaryMuscles,
                loadingType: .barbell, laterality: .bilateral, tracking: .weightReps)
        }
    }

    /// The usual rest after a set of it, in seconds.
    func rest(_ id: String) -> Int {
        rows[id]?.mechanic == "isolation" ? RestSetting().accessory : RestSetting().compound
    }

    func lifter(_ gym: Set<String>, new: Bool, avoid: Set<String> = []) -> ReadyPrograms.Lifter {
        let kit = GymGear.full(Array(gym), items: items)
        return ReadyPrograms.Lifter(
            experience: new ? .new : .intermediate, exercise: exercise,
            canDo: { [rows] id in
                guard let row = rows[id], !avoid.contains(row.movementPattern) else { return false }
                return GymGear.missing(row.equipment, owned: kit).isEmpty
            })
    }

    @Test("in a full gym, or with the kit it is for, every version keeps every muscle in range exactly as written")
    func asWritten() {
        for program in ready.programs {
            for version in program.versions {
                let kit = program.kit.map { Set($0) } ?? Self.everything
                let who = lifter(kit, new: program.id == ReadyPrograms.first)
                #expect(
                    ready.fitted(version, goal: program.goal, to: who) == version.days,
                    "\(program.name), \(version.days.count) days: \(ReadyPrograms.sets(version.days, exercise: exercise))"
                )
            }
        }
    }

    @Test("every gym with something to pull on gets each program with every muscle in range", arguments: gyms.keys)
    func everyGym(_ gym: String) throws {
        let kit = try #require(Self.gyms[gym])
        for program in ready.programs where program.kit == nil {
            let new = program.id == ReadyPrograms.first
            for version in program.versions {
                let who = lifter(kit, new: new)
                let days = ready.fitted(version, goal: program.goal, to: who)
                let name = "\(gym), \(program.name), \(version.days.count) days"
                #expect(days.count == version.days.count, "\(name)")
                #expect(days.flatMap(\.lifts).allSatisfy { who.canDo($0.exercise) }, "\(name)")
                #expect(days.allSatisfy { Set($0.lifts.map(\.exercise)).count == $0.lifts.count }, "\(name)")
                #expect(
                    ReadyPrograms.inRange(days, goal: program.goal, experience: who.experience, exercise: exercise),
                    "\(name): \(ReadyPrograms.sets(days, exercise: exercise))")
            }
        }
    }

    @Test("with no equipment the week gets shorter until every day has enough to do")
    func bodyweight() throws {
        let bare = lifter([], new: false)
        for program in ready.programs where program.kit == nil && program.versions.count > 1 {
            #expect(ready.suits(program, lifter: bare), "\(program.name)")
            let days = ready.week(program, days: 6, for: bare)
            #expect(days.count >= 2 && days.allSatisfy { $0.lifts.count >= 3 }, "\(program.name): \(days)")
        }
        let back = try #require(ready.program("back-first"))
        #expect(!ready.suits(back, lifter: bare))
        #expect(ready.suits(back, lifter: lifter(["dumbbell"], new: false)))
        let full = ready.week(ready.programs[1], days: 6, for: lifter(Self.everything, new: false))
        #expect(full.count == 6)
    }

    @Test("a sore shoulder takes overhead pressing out")
    func limits() throws {
        let program = try #require(ready.program("stronger-big-lifts"))
        let who = lifter(Self.everything, new: false, avoid: ["vertical_push"])
        let days = ready.fitted(program.version(days: 3), goal: program.goal, to: who)
        #expect(!days.flatMap(\.lifts).contains { rows[$0.exercise]?.movementPattern == "vertical_push" })
    }

    @Test("strength squats and benches at least twice a week, in sets of 4–6 first")
    func strength() throws {
        let program = try #require(ready.program("stronger-big-lifts"))
        for version in program.versions {
            for lift in ["back-squat", "barbell-bench-press"] {
                let sets = version.days.flatMap(\.lifts).filter { $0.exercise == lift }
                #expect(sets.count >= 2)
                #expect(sets.contains { $0.reps == Bounds(min: 4, max: 6) })
            }
        }
    }

    @Test("two answers lead to one program")
    func picks() {
        let pick = { (want: ReadyPrograms.Want, days: Int, experience: Experience) in
            ready.pick(want, days: days, experience: experience)?.id
        }
        #expect(pick(.muscle, 4, .intermediate) == "muscle-all-over")
        #expect(pick(.muscle, 2, .intermediate) == "two-days-a-week")
        #expect(pick(.glutes, 2, .advanced) == "glutes-and-legs-first")
        #expect(pick(.strength, 3, .new) == "first-full-body")
        #expect(
            ReadyPrograms.Want.allCases.allSatisfy { ready.pick($0, days: 3, experience: .intermediate) != nil })
    }

    @Test("more days than a program is written for gives its longest week")
    func longestWeek() throws {
        let program = try #require(ready.program("first-full-body"))
        #expect(program.version(days: 6).days.count == 4)
        #expect(program.version(days: 1).days.count == 2)
    }
}
