import Contracts
import Foundation
import SwiftData
import Testing

@testable import Store

@MainActor
@Suite("The same program with a friend")
struct ProgramBookTogetherTests {
    let container: ModelContainer
    let book: ProgramBook

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        book = ProgramBook(context: container.mainContext)
    }

    private var outbox: [OutboxEntry] {
        (try? container.mainContext.fetch(FetchDescriptor<OutboxEntry>())) ?? []
    }

    private func sent(_ kind: OutboxEntry.Kind) -> [String] { outbox.filter { $0.kind == kind }.map(\.recordID) }

    private var curl: CustomExerciseRecord {
        CustomExerciseRecord(
            id: CustomExerciseID(), name: "Towel Curl", movementPattern: "curl", primaryMuscles: ["biceps"],
            equipment: ["other"], loadingType: "bodyweight", mechanic: "isolation", laterality: "bilateral",
            tracking: "weight_reps", icon: "curl", equipmentBadge: "other")
    }

    @Test("a program keeps the one link it was first sent with")
    func link() {
        let program = book.start(ProgramBookTests.plan, startOn: .now)
        #expect(!program.hasLink)
        let url = book.link(to: program)
        #expect(url.absoluteString.hasPrefix("https://mcp.gettopset.app/p/") && url.lastPathComponent.count == 10)
        #expect(book.link(to: program) == url)
        #expect(sent(.putProgramLink) == ["\(program.id):\(url.lastPathComponent)"])
    }

    @Test("starting a friend's runs the lifter's own copy, with the exercises the friend made for it")
    func starts() throws {
        let (used, other) = (curl, curl)
        var plan = ProgramBookTests.plan
        plan.days[0].prescriptions[1].exerciseID = used.id.rawValue
        let shared = SharedProgramRecord(
            athleteID: "ath_maya", displayName: "Maya", plan: plan, exercises: [used, other])
        let program = book.startTogether(plan, from: shared, code: "7K3M9Q2X5V", startOn: .now)
        #expect(book.activeProgram()?.id == program.id)
        #expect(sent(.joinProgram) == ["\(program.id):7K3M9Q2X5V"])
        #expect(sent(.putExercise) == [used.id.rawValue])
        #expect(Catalog.exercise(used.id.rawValue)?.name == "Towel Curl")
        let kinds = [OutboxEntry.Kind.joinProgram, .putProgram, .putExercise]
        #expect(kinds.sorted { $0.order < $1.order } == [.putExercise, .putProgram, .joinProgram])
    }

    @Test("with four people on it already, the copy starts alone")
    func startsAlone() {
        let shared = SharedProgramRecord(
            athleteID: "ath_maya", displayName: "Maya", full: true, plan: ProgramBookTests.plan)
        book.startTogether(shared.plan, from: shared, code: nil, startOn: .now)
        #expect(sent(.joinProgram).isEmpty && sent(.putProgram).count == 1)
    }

    @Test("stopping drops the link and leaves the friends, and the program goes on")
    func stops() {
        let program = book.start(ProgramBookTests.plan, startOn: .now)
        _ = book.link(to: program)
        let state = FriendsState(at: .now)
        container.mainContext.insert(state)
        var tab = state.tab
        tab.together = ProgramTogetherRecord(programID: program.id, partners: [])
        state.apply(tab, at: .now)
        book.stopTogether(program)
        #expect(!program.hasLink && state.tab.together == nil && program.status == .active)
        #expect(sent(.putProgramLink).isEmpty && sent(.leaveProgram) == [program.id])
    }

    @Test("a friend's exercises are known while their program is read, and forgotten after")
    func lends() {
        let record = curl
        #expect(Catalog.lend([record]) == [record.id.rawValue])
        #expect(Catalog.lend([record]).isEmpty)
        Catalog.unregister([record.id.rawValue])
        #expect(Catalog.exercise(record.id.rawValue) == nil)
    }
}
