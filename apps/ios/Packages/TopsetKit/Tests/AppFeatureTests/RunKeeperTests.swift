import Foundation
import Health
import Store
import SwiftData
import Testing
import Training

@testable import AppFeature

@MainActor
@Suite("RunKeeper")
struct RunKeeperTests {
    let url = FileManager.default.temporaryDirectory.appending(path: "keeper-\(UUID().uuidString).txt")

    @Test("a run saved just before the app closed is not brought back a second time")
    func alreadySaved() async throws {
        let container = try TopsetStore.makeContainer(inMemory: true)
        let start = Date(timeIntervalSinceReferenceDate: 788_918_400)
        WorkoutLog(context: container.mainContext).logRun(
            RunEntry(exerciseID: RunExercises.walk, startedAt: start, metres: 900, seconds: 600))
        let header = RunJournal.Header(startedAt: start, walking: true, treadmill: false, unitMetres: 1000)
        try Data((header.line + "\n").utf8).write(to: url)

        let keeper = RunKeeper(container: container, journal: RunJournalFile(url: url))
        keeper.reopen()
        for _ in 0..<200 where FileManager.default.fileExists(atPath: url.path(percentEncoded: false)) {
            try await Task.sleep(for: .milliseconds(10))
        }
        #expect(!FileManager.default.fileExists(atPath: url.path(percentEncoded: false)))
        #expect(keeper.current == nil && !keeper.cameBack)
    }

    @Test("one run at a time: a second start leaves the first alone")
    func oneAtATime() throws {
        let keeper = RunKeeper(
            container: try TopsetStore.makeContainer(inMemory: true), journal: RunJournalFile(url: url))
        keeper.open(RunStart(walking: true, treadmill: true))
        keeper.open(RunStart(walking: false, treadmill: false))
        #expect(keeper.current?.walking == true)
        keeper.close()
        #expect(keeper.current == nil)
    }
}
