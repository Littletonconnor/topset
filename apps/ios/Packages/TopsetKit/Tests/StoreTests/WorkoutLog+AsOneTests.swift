import Foundation
import SwiftData
import Testing
import Training

@testable import Store

@MainActor
@Suite("Workout log: one tap, one save")
struct WorkoutLogAsOneTests {
    let container: ModelContainer
    let log: WorkoutLog

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        log = WorkoutLog(context: container.mainContext)
    }

    private func bench() throws -> WorkoutExercise {
        log.add(try #require(Catalog.exercise("barbell-bench-press")), to: log.start(), for: nil)
    }

    @Test("typed numbers, the RPE and the check are saved together, at the end")
    func savesOnce() throws {
        let context = container.mainContext
        let set = try #require(try bench().orderedSets.first)
        let id = set.id
        log.asOne { log in
            log.update(set, loadLb: 190, reps: 7)
            log.rate(set, rpe: 9)
            log.log(set, via: .row, restSeconds: 90)
            #expect(context.hasChanges)
        }
        #expect(!context.hasChanges)
        let other = ModelContext(container)
        let saved = try #require(
            try other.fetch(FetchDescriptor<WorkoutSet>(predicate: #Predicate { $0.id == id })).first)
        #expect(saved.loadLb == 190)
        #expect(saved.reps == 7)
        #expect(saved.rpe == 9)
        #expect(saved.isLogged)
    }

    @Test("the workout joins the outbox once for the tap")
    func queuesOnce() throws {
        let set = try #require(try bench().orderedSets.first)
        let entry = { try container.mainContext.fetch(FetchDescriptor<OutboxEntry>()).first }
        let before = try #require(try entry()).revision
        log.asOne { log in
            log.update(set, loadLb: 190, reps: 7)
            log.log(set, via: .row, restSeconds: 90)
        }
        #expect(try #require(try entry()).revision == before + 1)
    }

    @Test("one inside another waits for the outer one's save")
    func nested() throws {
        let set = try #require(try bench().orderedSets.first)
        let logged = log.asOne { log in
            log.asOne { $0.log(set, via: .row, restSeconds: 0) }
            #expect(container.mainContext.hasChanges)
            return set.isLogged
        }
        #expect(logged)
        #expect(!container.mainContext.hasChanges)
    }
}
