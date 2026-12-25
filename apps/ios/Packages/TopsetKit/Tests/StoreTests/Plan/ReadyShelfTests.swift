import Contracts
import Testing
import Training

@testable import Store

@Suite("The library of ready-made programs")
struct ReadyShelfTests {
    let four: [Weekday] = [.mon, .tue, .thu, .fri]

    func input(
        days: [Weekday], equipment: Set<GymEquipment> = Set(GymEquipment.allCases)
    ) -> ReadyProgram.Input {
        ReadyProgram.Input(
            experience: .intermediate, weekdays: days,
            kit: GymGear.full(equipment.map(\.rawValue), items: EquipmentList.items))
    }

    @Test("a program for certain equipment uses nothing else, whatever the gym has")
    func ownKit() throws {
        for program in ReadyProgram.all {
            guard let kit = program.kit else { continue }
            let plan = try #require(ReadyProgram.make(program, for: input(days: four))).plan
            let owned = GymGear.full(kit, items: EquipmentList.items)
            for id in plan.days.flatMap(\.prescriptions).map(\.exerciseID) {
                let exercise = try #require(Catalog.exercise(id))
                #expect(GymGear.missing(exercise.equipment, owned: owned).isEmpty, "\(program.name): \(id)")
            }
        }
    }

    @Test("at home the home shelf comes first, and a program with nothing to pull on is left out")
    func shelves() {
        let gym = ReadyShelf.all(for: input(days: four))
        #expect(gym.first?.shelf == .allOver)
        #expect(gym.flatMap(\.programs).count == ReadyProgram.all.count)
        let bare = ReadyShelf.all(for: input(days: four, equipment: []))
        #expect(bare.first?.shelf == .atHome)
        let names = bare.flatMap(\.programs).map(\.id)
        #expect(!names.contains("back-first"))
        #expect(names.contains("just-bands") && names.contains("first-full-body"))
    }

    @Test("the shelves are ready well before the page has slid in")
    func shelvesAreQuick() async throws {
        let home = input(days: four, equipment: [.dumbbell, .bench])
        #expect(await ReadyShelf.find(for: home) == ReadyShelf.all(for: home))
        let clock = ContinuousClock()
        let times = (0..<5).map { _ in clock.measure { _ = ReadyShelf.all(for: home) } }
        #expect(try #require(times.min()) < .milliseconds(50))
    }

    @Test("the weekend program stays on the weekend, and 30-minute workouts take about 30")
    func shortOnTime() throws {
        let weekend = try #require(ReadyProgram.all.first { $0.id == "weekend-lifter" })
        let plan = try #require(ReadyProgram.make(weekend, for: input(days: four))).plan
        #expect(plan.days.map(\.weekday) == [.sat, .sun])
        for id in ["three-thirty-minute-workouts", "five-thirty-minute-workouts"] {
            let program = try #require(ReadyProgram.all.first { $0.id == id })
            let week = try #require(ReadyProgram.make(program, for: input(days: ReadyProgram.usualDays(5)))).plan
            #expect(week.days.allSatisfy { PlanText.minutes($0) <= 30 }, "\(id)")
        }
    }
}
