import Foundation
import SwiftData
import Testing
import Training

@testable import Logging
@testable import Store

@MainActor
@Suite("Sets being edited when the app ends")
struct KeptEditsTests {
    let container: ModelContainer
    let log: WorkoutLog
    let workout: Workout
    private let defaults: UserDefaults

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        log = WorkoutLog(context: container.mainContext)
        workout = log.start()
        let bench = log.add(try #require(Catalog.exercise("barbell-bench-press")), to: workout, for: nil)
        for set in bench.orderedSets.filter({ $0.type.isWork }) {
            log.update(set, loadLb: 185, reps: 5)
            log.log(set, via: .row, restSeconds: 0)
        }
        #expect(log.finish(workout) != nil)
        defaults = try #require(UserDefaults(suiteName: "kept-edits-\(UUID().uuidString)"))
    }

    private func edited() throws -> [LiftEdit] {
        var edits = WorkoutLog.edits(of: workout)
        let first = try #require(edits.first?.sets.first)
        first.loadLb = 135
        edits[0].addSet()
        let added = try #require(edits.first?.sets.last)
        added.reps = 12
        return edits
    }

    @Test("a changed number, an added set and a deleted one all come back, and the workout hasn't moved")
    func comesBack() throws {
        var edits = try edited()
        edits[0].sets.remove(at: 1)
        KeptEdits(edits, of: workout).keep(in: defaults)
        let opened = KeptEdits.opening(workout, in: defaults)
        #expect(opened[0].sets.map(\.input) == edits[0].sets.map(\.input))
        #expect(WorkoutLog.isChanged(opened))
        #expect(!WorkoutLog.isChanged(WorkoutLog.edits(of: workout)))
        log.save(opened, to: workout)
        let last = try #require(workout.orderedExercises[0].orderedSets.last { $0.isLogged })
        #expect(last.reps == 12)
    }

    @Test("they are dropped once saved or left, after a day, and when the workout changed since")
    func dropped() throws {
        let kept = KeptEdits(try edited(), of: workout)
        kept.keep(in: defaults)
        let late = Date.now.addingTimeInterval(KeptEdits.longest + 60)
        #expect(!WorkoutLog.isChanged(KeptEdits.opening(workout, at: late, in: defaults)))
        workout.rev += 1
        #expect(!WorkoutLog.isChanged(KeptEdits.opening(workout, in: defaults)))
        workout.rev -= 1
        #expect(WorkoutLog.isChanged(KeptEdits.opening(workout, in: defaults)))
        KeptEdits.forget(in: defaults)
        #expect(!WorkoutLog.isChanged(KeptEdits.opening(workout, in: defaults)))
    }
}
