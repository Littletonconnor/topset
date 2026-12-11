import Contracts
import Foundation
import SwiftData
import Testing

@testable import Store

@MainActor
@Suite("Session record from a workout")
struct SessionRecordWorkoutTests {
    @Test("only logged sets reach the server")
    func loggedOnly() throws {
        let container = try TopsetStore.makeContainer(inMemory: true)
        let log = WorkoutLog(context: container.mainContext)
        let workout = log.start()
        let entry = log.add(try #require(Catalog.exercise("barbell-bench-press")), to: workout, for: nil)
        let first = try #require(entry.orderedSets.first)
        log.update(first, loadLb: 185, reps: 8)
        log.log(first, via: .row, restSeconds: 0)
        let record = try #require(SessionRecord(workout: workout, athleteID: AthleteID()))
        #expect(record.exercises.count == 1)
        #expect(record.exercises.first?.sets.count == 1)
        #expect(record.exercises.first?.sets.first?.loadLb == 185)
        #expect(record.status == .inProgress)
    }
}
