import Contracts
import Foundation
import SwiftData
import Testing
import Training

@testable import Store

@MainActor
@Suite("Programs follow the rest setting")
struct ProgramBookRestTests {
    let container: ModelContainer
    let book: ProgramBook
    let defaults: UserDefaults

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        book = ProgramBook(context: container.mainContext)
        defaults = try #require(UserDefaults(suiteName: "rest-\(UUID().uuidString)"))
    }

    private func plan(_ name: String = "Mine") -> ProgramSpec {
        let slot = { (id: String) in
            Prescription(
                slotKey: "", exerciseID: id, sets: 3, reps: WireRange(min: 8, max: 12), target: .rpe,
                rpe: WireRange(min: 8, max: 8), restSeconds: 120)
        }
        return ProgramSpec(
            name: name, goal: "muscle", weeks: 6,
            days: [
                ProgramDay(
                    dayKey: "", name: "A", weekday: .mon, prescriptions: [slot("back-squat"), slot("leg-extension")])
            ])
    }

    private func rests(_ program: Program) -> [Int?] {
        program.current?.plan.days.flatMap(\.prescriptions).map(\.restSeconds) ?? []
    }

    @Test("rests Topset wrote come off once, and one the lifter changed stays")
    func clears() throws {
        let program = book.start(plan(), startOn: .now)
        var edited = try #require(program.current?.plan)
        edited.days[0].prescriptions[1].restSeconds = 60
        book.save(edited, to: program)
        book.followRestSetting(defaults)
        #expect(rests(program) == [nil, 60])
        #expect(program.current?.number == 3)
        var again = try #require(program.current?.plan)
        again.days[0].prescriptions[0].restSeconds = 120
        book.save(again, to: program)
        book.followRestSetting(defaults)
        #expect(rests(program) == [120, 60])
    }

    @Test("an AI's rests stay")
    func keepsAI() {
        let program = book.start(plan(), startOn: .now, by: Authorship(name: "Claude"), at: .now)
        book.followRestSetting(defaults)
        #expect(rests(program) == [120, 120])
    }

    @Test("only the 30-minute programs carry rests, and they keep them")
    func shortRests() throws {
        let own = ReadyProgram.all.filter { ReadyProgram.restsAreItsOwn($0.name) }
        #expect(own.map(\.id) == ["three-thirty-minute-workouts", "five-thirty-minute-workouts"])
        let program = book.start(plan(try #require(own.first).name), startOn: .now)
        book.followRestSetting(defaults)
        #expect(rests(program) == [120, 120])
    }
}
