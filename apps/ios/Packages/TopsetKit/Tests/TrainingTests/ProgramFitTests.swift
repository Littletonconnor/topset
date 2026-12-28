import Testing

@testable import Training

@Suite("Program fit")
struct ProgramFitTests {
    private struct Lift: Decodable {
        var name: String
        var movementPattern: String?
        var primaryMuscles: [String]
        var secondaryMuscles: [String]
        var missingEquipment: [String]
        /// The fixture names it only on a lift taken out.
        var isRemoved: Bool

        private enum CodingKeys: CodingKey {
            case name, movementPattern, primaryMuscles, secondaryMuscles, missingEquipment, removed
        }

        init(from decoder: any Decoder) throws {
            let row = try decoder.container(keyedBy: CodingKeys.self)
            name = try row.decode(String.self, forKey: .name)
            movementPattern = try row.decodeIfPresent(String.self, forKey: .movementPattern)
            primaryMuscles = try row.decode([String].self, forKey: .primaryMuscles)
            secondaryMuscles = try row.decode([String].self, forKey: .secondaryMuscles)
            missingEquipment = try row.decode([String].self, forKey: .missingEquipment)
            isRemoved = try row.decodeIfPresent(Bool.self, forKey: .removed) ?? false
        }
    }

    private struct Slot: Decodable {
        var id: String
        var sets: Int
    }

    private struct DayCase: Decodable {
        var name: String
        var weekday: String?
        var minutes: Int
        var exercises: [Slot]
    }

    private struct InputCase: Decodable {
        var weeks: Int
        var goal: Goal
        var schedule: String
        var days: [DayCase]
        var lifter: ProgramFit.Lifter
        var gym: ProgramFit.Gym?
        var focus: [Muscle]
        var newLifts: Int
    }

    @Test("every case in fit.json")
    func fixtureCases() throws {
        let doc = try rawFixture("fit")
        let lifts: [String: Lift] = try doc["exercises"].decode()
        #expect(!doc["cases"].items.isEmpty)
        for testCase in doc["cases"].items {
            let raw: InputCase = try testCase["input"].decode()
            let days = raw.days.map { day in
                ProgramFit.Day(
                    name: day.name, weekday: day.weekday, minutes: day.minutes,
                    exercises: day.exercises.compactMap { slot in
                        lifts[slot.id].map {
                            ProgramFit.Exercise(
                                id: slot.id, name: $0.name, sets: slot.sets, movementPattern: $0.movementPattern,
                                primaryMuscles: $0.primaryMuscles, secondaryMuscles: $0.secondaryMuscles,
                                missingEquipment: $0.missingEquipment, isRemoved: $0.isRemoved)
                        }
                    })
            }
            let input = ProgramFit.Input(
                weeks: raw.weeks, goal: raw.goal, schedule: raw.schedule, days: days, lifter: raw.lifter, gym: raw.gym,
                focus: raw.focus, newLifts: raw.newLifts)
            try expectMatch(ProgramFit(input), testCase["expected"], testCase["name"].text)
        }
    }

    @Test("a limit is matched by its words, in any case")
    func limitWords() {
        #expect(LimitRules.rule(area: "Left Shoulder", note: "No overhead")?.patterns.contains("vertical_push") == true)
        #expect(LimitRules.rule(area: "Lower back", note: "Careful")?.patterns == ["hinge", "olympic"])
        #expect(LimitRules.rule(area: "Asthma", note: "Keep rests long") == nil)
    }
}
