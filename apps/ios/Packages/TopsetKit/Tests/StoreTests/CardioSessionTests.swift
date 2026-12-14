import Foundation
import Store
import SwiftData
import Testing
import Training

@MainActor
@Suite("Cardio for Apple Health")
struct CardioSessionTests {
    let container: ModelContainer
    let log: WorkoutLog

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        log = WorkoutLog(context: container.mainContext)
    }

    @Test("a rower piece becomes a rowing session with its distance; lifts and holds don't")
    func rower() throws {
        let workout = log.start()
        let rower = log.add(try #require(Catalog.exercise("rowing-machine")), to: workout, for: nil)
        _ = log.add(try #require(Catalog.exercise("plank")), to: workout, for: nil)
        let piece = try #require(rower.orderedSets.first)
        log.measure(piece, durationS: 118, distanceM: 500)
        log.log(piece, via: .row, restSeconds: 0)
        _ = log.finish(workout)
        let sessions = CardioSession.of(workout)
        #expect(sessions.count == 1)
        #expect(sessions.first?.kind == .rowing)
        #expect(sessions.first?.metres == 500)
        #expect(sessions.first?.externalID == "\(workout.id):\(rower.id)")
        let span = (sessions.first?.end ?? .now).timeIntervalSince(sessions.first?.start ?? .now)
        #expect(span > 0 && span <= 118)
    }
}
