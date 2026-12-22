import Foundation
import Store
import SwiftData
import Testing
import Training

@testable import Logging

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
}
