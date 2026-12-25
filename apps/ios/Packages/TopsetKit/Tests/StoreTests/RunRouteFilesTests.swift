import Contracts
import Foundation
import SwiftData
import Testing
import Training

@testable import Store

@Suite("Routes on the phone")
@MainActor
struct RunRouteFilesTests {
    let container: ModelContainer
    let files: RunRouteFiles
    let log: WorkoutLog

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        files = RunRouteFiles(folder: FileManager.default.temporaryDirectory.appending(path: "routes-\(UUID())"))
        log = WorkoutLog(context: container.mainContext, routes: files)
    }

    private func walk(with route: Bool = true) throws -> Workout {
        let places = (0...10).map { RunTrack.Point(latitude: 40 + Double($0) / 1000, longitude: -74) }
        return try #require(
            log.logRun(
                RunEntry(
                    exerciseID: RunExercises.walk, startedAt: .now.addingTimeInterval(-900), metres: 1100, seconds: 800,
                    route: route ? RunRoute(lines: [places]) : nil)))
    }

    private func route(of workout: Workout) async -> RunRoute? {
        await files.load(workoutID: workout.id, exerciseID: RunExercises.walk)
    }

    @Test("a saved walk's route reads back, and one without has none")
    func saved() async throws {
        let walked = try walk()
        let treadmill = try walk(with: false)
        #expect(await route(of: walked)?.lines.first?.count == 11)
        #expect(await route(of: treadmill) == nil)
    }

    @Test("deleting a walk deletes its route and leaves the others")
    func deleted() async throws {
        let gone = try walk()
        let kept = try walk()
        log.delete(gone)
        #expect(await route(of: gone) == nil)
        #expect(await route(of: kept) != nil)
    }

    @Test("deleting everything leaves no route, and doing it twice is fine")
    func removedAll() async throws {
        let walked = try walk()
        files.removeAll()
        files.removeAll()
        #expect(await route(of: walked) == nil)
    }

    @Test("routes stay out of the phone's backups")
    func notBackedUp() throws {
        _ = try walk()
        #expect(try files.folder.resourceValues(forKeys: [.isExcludedFromBackupKey]).isExcludedFromBackup == true)
    }

    @Test("what syncs says nothing of the route")
    func neverSent() throws {
        let walked = try walk()
        let record = try #require(SessionRecord(workout: walked, athleteID: AthleteID()))
        let sent = String(decoding: try JSONEncoder().encode(record), as: UTF8.self)
        #expect(!sent.contains("route") && !sent.contains("latitude"))
    }
}
