import Foundation
import SwiftData
import Testing
import Training

@testable import Logging
@testable import Store

@MainActor
@Suite("Logging a set from anywhere")
struct SetCheckTests {
    let container: ModelContainer
    let log: WorkoutLog

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        log = WorkoutLog(context: container.mainContext)
    }

    @Test("a set with no weight asks for it and logs nothing; with one it logs and rests")
    func missingWeight() throws {
        let workout = log.start()
        let entry = log.add(try #require(Catalog.exercise("barbell-bench-press")), to: workout, for: nil)
        let set = try #require(entry.orderedSets.first)
        log.update(set, loadLb: nil, reps: 8)
        #expect(SetCheck.missingField(set) == .weight)
        #expect(!SetCheck.log(set, via: .row, with: log, athlete: nil))
        #expect(!set.isLogged)
        log.update(set, loadLb: 135, reps: 8)
        #expect(SetCheck.missingField(set) == nil)
        #expect(SetCheck.log(set, via: .row, with: log, athlete: nil))
        #expect(set.isLogged)
        #expect(workout.restEndsAt != nil)
    }

    @Test("a lift's last set ends the rest that was running")
    func lastSet() throws {
        let workout = log.start()
        let entry = log.add(try #require(Catalog.exercise("barbell-bench-press")), to: workout, for: nil)
        for set in entry.orderedSets {
            log.update(set, loadLb: 135, reps: 8)
            SetCheck.log(set, via: .row, with: log, athlete: nil)
        }
        #expect(workout.restEndsAt == nil)
    }

    @Test("a workout of every kind of lift, ended partway with no goodbye, opens again with every set in it")
    func everyKindSurvives() throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: "every-kind-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appending(path: "default.store")
        let aside = folder.appending(path: "Set aside")
        let (before, next) = try logAllButOne(on: TopsetStore.openOnDisk(at: url, setAsideIn: aside))
        let phone = try TopsetStore.openOnDisk(at: url, setAsideIn: aside)
        let workout = try #require(WorkoutLog(context: phone.mainContext).activeWorkout())
        #expect(Self.figures(of: workout) == before)
        #expect(before.count { $0.loggedAt != nil } == before.count - 1)
        #expect(next != nil)
        #expect(WorkoutProgress(workout).current?.id == next)
        // The new lifter's own details wait beside it.
        let waiting = try phone.mainContext.fetch(FetchDescriptor<OutboxEntry>())
        #expect(waiting.count { $0.recordID == workout.id } == 1)
    }

    /// Logs every set of a workout of every kind but the last, in the order the
    /// page offers them. Returns its sets, and the id of the one left.
    private func logAllButOne(on phone: ModelContainer) throws -> (sets: [Figures], next: String?) {
        // The rows below live only while their container does.
        try withExtendedLifetime(phone) {
            let log = WorkoutLog(context: phone.mainContext)
            let athlete = Profile(context: phone.mainContext).create(
                name: "Sam", account: .init(email: nil, appleUserID: nil), goal: .strength, experience: .intermediate)
            DemoSeed.startEveryKind(for: athlete, in: phone.mainContext, at: .now)
            let workout = try #require(log.activeWorkout())
            for _ in 1..<workout.exercises.flatMap(\.sets).count {
                let set = try #require(WorkoutProgress(workout).current)
                #expect(SetCheck.log(set, via: .row, with: log, athlete: athlete), "\(set.exercise?.name ?? "")")
                SetCheck.moveLoads(after: set, with: log)
            }
            return (Self.figures(of: workout), WorkoutProgress(workout).current?.id)
        }
    }

    /// A set as the lifter would check it.
    private struct Figures: Equatable {
        let id: String
        let numbers: SetInput
        let loggedAt: Date?
    }

    private static func figures(of workout: Workout) -> [Figures] {
        workout.orderedExercises.flatMap(\.orderedSets).map {
            Figures(id: $0.id, numbers: $0.input, loggedAt: $0.completedAt)
        }
    }
}
