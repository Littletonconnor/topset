import Foundation
import HistoryFiles
import SwiftData
import Testing
import Training

@testable import Store

@MainActor
@Suite("A file handed to Topset")
struct HistoryImporterArrivalTests {
    let container: ModelContainer
    let importer: HistoryImporter
    let defaults: UserDefaults

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        defaults = try #require(UserDefaults(suiteName: "import-tests-\(UUID().uuidString)"))
        importer = HistoryImporter(context: container.mainContext, defaults: defaults)
        _ = Profile(context: container.mainContext).create(
            name: "", account: .init(email: nil, appleUserID: nil), goal: .strength, experience: .intermediate)
    }

    @Test("a file goes straight in, and Undo takes it back out")
    func added() async throws {
        let arrival = await importer.bringIn(Data(HistoryImporterTests.text.utf8), fileName: "strong.csv")
        guard case .added(let added) = arrival else {
            Issue.record("not added")
            return
        }
        #expect(added.workouts == 2)
        #expect(try container.mainContext.fetchCount(FetchDescriptor<Workout>()) == 2)
        importer.undo(added)
        #expect(try container.mainContext.fetchCount(FetchDescriptor<Workout>()) == 0)
    }

    @Test("the same file again says it's here already")
    func again() async throws {
        let data = Data(HistoryImporterTests.text.utf8)
        _ = await importer.bringIn(data, fileName: "strong.csv")
        #expect(await importer.bringIn(data, fileName: "strong.csv") == .alreadyHere(workouts: 2, from: .strong))
    }

    @Test("a file with no workouts, and one that is gone, say so")
    func nothing() async {
        #expect(await importer.bringIn(Data("a,b\n1,2".utf8), fileName: "x.csv") == .notWorkouts(.unknownFormat))
        let timed = Data("Date,Exercise,Weight (lbs),Reps\n2024-04-02,Plank,,".utf8)
        #expect(await importer.bringIn(timed, fileName: "x.csv") == .notWorkouts(.empty))
        #expect(await importer.bringIn(from: URL(filePath: "/nowhere/x.csv")) == .unopened)
    }
}
