import Contracts
import DesignSystem
import Foundation
import Store
import SwiftData
import Testing

@testable import Programs

@MainActor
@Suite("Ask your AI picture")
struct AskSkyTests {
    let container: ModelContainer
    let program: Program

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        program = ProgramBook(context: container.mainContext).start(Self.plan, startOn: .now)
    }

    private static func lift(_ id: String, sets: Int, target: LoadTarget) -> Prescription {
        Prescription(slotKey: "", exerciseID: id, sets: sets, reps: WireRange(min: 4, max: 6), target: target)
    }

    private static let plan = ProgramSpec(
        name: "Strength", goal: "strength", weeks: 8,
        days: [
            ProgramDay(
                dayKey: "", name: "Lower", weekday: .mon,
                prescriptions: [
                    lift("back-squat", sets: 4, target: .load(lb: 235)),
                    lift("dumbbell-lunge", sets: 3, target: .load(lb: 40)),
                ]),
            ProgramDay(
                dayKey: "", name: "Pull", weekday: .thu,
                prescriptions: [lift("deadlift", sets: 3, target: .load(lb: 315))]),
        ])

    private func key(_ day: Int) throws -> String { try #require(program.current?.plan.days[day].dayKey) }

    private func sky(_ topic: AskTopic) -> AskSky { AskSky(topic, in: container.mainContext) }

    @Test("a day shows its own lifts with a plate for every set, under its name")
    func day() throws {
        let sky = sky(.day(date: .now, dayKey: try key(0), programID: program.id, dayName: "Lower"))
        #expect(sky.picture == .lifts([.init("back-squat", sets: 4), .init("dumbbell-lunge", sets: 3)]))
        #expect(sky.eyebrow == "Lower")
    }

    @Test("a day of one lift shows its lifter")
    func oneLift() throws {
        let sky = sky(.day(date: .now, dayKey: try key(1), programID: program.id, dayName: "Pull"))
        #expect(sky.picture == .lifter("deadlift"))
    }

    @Test("a barbell lift stands beside its loaded bar, a dumbbell one alone")
    func exercise() throws {
        let day = try key(0)
        let squat = sky(.exercise(date: .now, dayKey: day, programID: program.id, exerciseID: "back-squat"))
        guard case .loaded("back-squat", let plates) = squat.picture else {
            Issue.record("the squat has no loaded bar")
            return
        }
        #expect(!plates.isEmpty)
        #expect(squat.eyebrow == "Today")
        let lunge = sky(.exercise(date: .now, dayKey: day, programID: program.id, exerciseID: "dumbbell-lunge"))
        #expect(lunge.picture == .lifter("dumbbell-lunge"))
    }

    @Test("a program shows a lifter for each day of its week, under its name")
    func week() {
        let sky = sky(.program(programID: program.id))
        #expect(sky.picture == .days(["back-squat", "deadlift"]))
        #expect(sky.eyebrow == "Strength")
    }

    @Test("with no program behind it, the ask keeps the lifter who suits it")
    func none() {
        #expect(sky(.newProgram) == AskSky(.newProgram))
        #expect(sky(.program(programID: "gone")) == AskSky(.program(programID: "gone")))
        #expect(sky(.newProgram).eyebrow == nil)
    }
}
