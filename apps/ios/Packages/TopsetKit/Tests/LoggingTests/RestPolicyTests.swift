import Foundation
import Store
import SwiftData
import Testing
import Training

@testable import Logging

@MainActor
@Suite("Rest policy")
struct RestPolicyTests {
    let container: ModelContainer
    let log: WorkoutLog

    init() throws {
        container = try TopsetStore.makeContainer(inMemory: true)
        log = WorkoutLog(context: container.mainContext)
    }

    private func firstSet(of exerciseID: String) throws -> WorkoutSet {
        let exercise = try #require(Catalog.exercise(exerciseID))
        return try #require(log.add(exercise, to: log.start(), for: nil).orderedSets.first)
    }

    @Test("compound and isolation sets rest by the lifter's settings")
    func bySetting() throws {
        let athlete = Athlete(
            displayName: "",
            email: nil,
            appleUserID: nil,
            signIn: .email,
            goal: .strength,
            experience: .intermediate
        )
        athlete.restCompoundSeconds = 180
        athlete.restIsolationSeconds = 60
        #expect(RestPolicy.seconds(after: try firstSet(of: "barbell-bench-press"), athlete: athlete) == 180)
        #expect(RestPolicy.seconds(after: try firstSet(of: "dumbbell-lateral-raise"), athlete: athlete) == 60)
    }

    @Test("warm-ups rest a minute and never ask for RPE")
    func warmups() throws {
        let set = try firstSet(of: "barbell-bench-press")
        log.setType(set, .warmup)
        #expect(RestPolicy.seconds(after: set, athlete: nil) == RestPolicy.warmupSeconds)
        #expect(!RestPolicy.asksForRPE(after: set, athlete: nil))
    }
}
