import Foundation
import HistoryFiles
import SwiftData
import Testing
import Training

@testable import Store

@MainActor
@Suite("Workouts from screenshots")
struct HistoryImporterPicturesTests {
    let container: ModelContainer
    let importer: HistoryImporter

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        let defaults = try #require(UserDefaults(suiteName: "import-tests-\(UUID().uuidString)"))
        importer = HistoryImporter(context: container.mainContext, defaults: defaults)
        _ = Profile(context: container.mainContext).create(
            name: "", account: .init(email: nil, appleUserID: nil), goal: .strength, experience: .intermediate)
    }

    private func picture(_ lines: String...) -> [PictureText] {
        lines.enumerated().map { row, line in
            PictureText(line, x: 0, y: Double(row) * 0.05, width: 0.5, height: 0.02)
        }
    }

    @Test("sets go under the lift Topset knows, not the note beneath it")
    func liftOverNote() async {
        let log = await importer.read(
            [picture("Push", "Dec 21, 2025", "Bench Press (Barbell)", "zzz qqq", "185 lb x 8", "185 lb x 7")],
            preferred: .pounds)
        #expect(log.workouts.first?.name == "Push")
        #expect(log.workouts.first?.lifts.map(\.name) == ["Bench Press (Barbell)"])
        #expect(log.workouts.first?.lifts.first?.sets.map(\.reps) == [8, 7])
    }

    @Test("a checked log goes in once, and Undo takes it back out")
    func added() async throws {
        let log = await importer.read([picture("Dec 21, 2025", "Bench Press", "185 lb x 8")], preferred: .pounds)
        guard case .added(let added) = await importer.bringIn(log) else {
            Issue.record("not added")
            return
        }
        #expect(added.workouts == 1)
        #expect(await importer.bringIn(log) == .alreadyHere(workouts: 1, from: .pictures))
        importer.undo(added)
        #expect(try container.mainContext.fetchCount(FetchDescriptor<Workout>()) == 0)
        #expect(await importer.bringIn(PictureLog()) == .noSetsInPictures)
    }
}
